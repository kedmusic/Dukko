import 'package:sqflite/sqflite.dart';

class DatabaseMigrations {
  static const int currentVersion = 6;

  static const List<String> defaultCategories = [
    'Grains',
    'Pulses',
    'Oil',
    'Snacks',
    'Beverages',
    'Household',
    'Vegetables',
  ];

  static final Map<int, Future<void> Function(DatabaseExecutor)> _migrations = {
    1: _createTables,
    2: _addIndexesAndSeedCategories,
    3: _addPurchasePaymentAndLatestPrice,
    4: _addSaleBillingFields,
    5: _createAppSettings,
    6: _addCustomerSupportAndCheckConstraints,
  };

  static Future<void> onCreate(Database database, int version) =>
      migrate(database, 0, version);

  static Future<void> onUpgrade(
    Database database,
    int oldVersion,
    int newVersion,
  ) =>
      migrate(database, oldVersion, newVersion);

  static Future<void> migrate(
    DatabaseExecutor database,
    int oldVersion,
    int newVersion,
  ) async {
    for (var version = oldVersion + 1; version <= newVersion; version++) {
      final migration = _migrations[version];
      if (migration == null) {
        throw StateError('Database migration $version is not defined.');
      }
      await migration(database);
    }
  }

  static Future<void> _createTables(DatabaseExecutor database) async {
    await database.execute('''
      CREATE TABLE categories (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL UNIQUE,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL
      )
    ''');

    await database.execute('''
      CREATE TABLE products (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        category_id INTEGER,
        name TEXT NOT NULL,
        barcode TEXT,
        unit TEXT NOT NULL,
        current_stock REAL NOT NULL DEFAULT 0,
        avg_cost_price INTEGER NOT NULL DEFAULT 0,
        selling_price INTEGER NOT NULL DEFAULT 0,
        min_stock_alert REAL NOT NULL DEFAULT 0,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        FOREIGN KEY (category_id) REFERENCES categories (id)
      )
    ''');

    await database.execute('''
      CREATE TABLE suppliers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        phone TEXT,
        address TEXT,
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL
      )
    ''');

    await database.execute('''
      CREATE TABLE purchases (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        supplier_id INTEGER,
        purchase_date TEXT NOT NULL,
        total_amount INTEGER NOT NULL,
        notes TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (supplier_id) REFERENCES suppliers (id)
      )
    ''');

    await database.execute('''
      CREATE TABLE purchase_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        purchase_id INTEGER NOT NULL,
        product_id INTEGER NOT NULL,
        quantity REAL NOT NULL,
        unit_cost_price INTEGER NOT NULL,
        total_price INTEGER NOT NULL,
        FOREIGN KEY (purchase_id) REFERENCES purchases (id) ON DELETE CASCADE,
        FOREIGN KEY (product_id) REFERENCES products (id)
      )
    ''');

    await database.execute('''
      CREATE TABLE sales (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sale_date TEXT NOT NULL,
        total_amount INTEGER NOT NULL,
        payment_mode TEXT NOT NULL DEFAULT 'CASH',
        notes TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await database.execute('''
      CREATE TABLE sale_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        sale_id INTEGER NOT NULL,
        product_id INTEGER NOT NULL,
        quantity REAL NOT NULL,
        selling_price INTEGER NOT NULL,
        cost_price_snapshot INTEGER NOT NULL,
        total_price INTEGER NOT NULL,
        FOREIGN KEY (sale_id) REFERENCES sales (id) ON DELETE CASCADE,
        FOREIGN KEY (product_id) REFERENCES products (id)
      )
    ''');

    await database.execute('''
      CREATE TABLE expenses (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        expense_date TEXT NOT NULL,
        category TEXT NOT NULL,
        amount INTEGER NOT NULL,
        notes TEXT,
        created_at TEXT NOT NULL
      )
    ''');

    await database.execute('''
      CREATE TABLE stock_movements (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        product_id INTEGER NOT NULL,
        movement_type TEXT NOT NULL,
        quantity REAL NOT NULL,
        unit_price INTEGER,
        reference_id INTEGER,
        notes TEXT,
        movement_date TEXT NOT NULL,
        created_at TEXT NOT NULL,
        FOREIGN KEY (product_id) REFERENCES products (id)
      )
    ''');
  }

  static Future<void> _addIndexesAndSeedCategories(
    DatabaseExecutor database,
  ) async {
    await database.execute(
      'CREATE INDEX IF NOT EXISTS idx_products_name ON products (name)',
    );
    await database.execute(
      'CREATE INDEX IF NOT EXISTS idx_products_barcode ON products (barcode)',
    );
    await database.execute(
      'CREATE INDEX IF NOT EXISTS idx_sales_sale_date ON sales (sale_date)',
    );
    await database.execute(
      'CREATE INDEX IF NOT EXISTS idx_purchases_purchase_date '
      'ON purchases (purchase_date)',
    );
    await database.execute(
      'CREATE INDEX IF NOT EXISTS idx_expenses_expense_date '
      'ON expenses (expense_date)',
    );
    await database.execute(
      'CREATE INDEX IF NOT EXISTS idx_stock_movements_product_id '
      'ON stock_movements (product_id)',
    );
    await database.execute(
      'CREATE INDEX IF NOT EXISTS idx_stock_movements_movement_date '
      'ON stock_movements (movement_date)',
    );

    final String createdAt = DateTime.now().toIso8601String();
    for (final String name in defaultCategories) {
      await database.insert(
        'categories',
        {'name': name, 'created_at': createdAt},
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    }
  }

  static Future<void> _addPurchasePaymentAndLatestPrice(
    DatabaseExecutor database,
  ) async {
    await database.execute(
      'ALTER TABLE purchases ADD COLUMN amount_paid INTEGER NOT NULL DEFAULT 0',
    );
    await database.execute(
      'ALTER TABLE products ADD COLUMN latest_purchase_price '
      'INTEGER NOT NULL DEFAULT 0',
    );
    await database.execute('''
      UPDATE products
      SET latest_purchase_price = COALESCE((
        SELECT pi.unit_cost_price
        FROM purchase_items pi
        JOIN purchases pu ON pu.id = pi.purchase_id
        WHERE pi.product_id = products.id
        ORDER BY pu.purchase_date DESC, pu.id DESC, pi.id DESC
        LIMIT 1
      ), 0)
    ''');
  }

  static Future<void> _addSaleBillingFields(
    DatabaseExecutor database,
  ) async {
    await database.execute('ALTER TABLE sales ADD COLUMN invoice_number TEXT');
    await database.execute(
      'ALTER TABLE sales ADD COLUMN discount_amount '
      'INTEGER NOT NULL DEFAULT 0',
    );
    await database.execute('''
      UPDATE sales
      SET invoice_number = 'INV-' || printf('%06d', id)
      WHERE invoice_number IS NULL
    ''');
    await database.execute(
      'CREATE UNIQUE INDEX IF NOT EXISTS idx_sales_invoice_number '
      'ON sales (invoice_number)',
    );
  }

  static Future<void> _createAppSettings(DatabaseExecutor database) async {
    await database.execute('''
      CREATE TABLE app_settings (
        setting_key TEXT PRIMARY KEY,
        setting_value TEXT NOT NULL
      )
    ''');
  }

  static Future<void> _addCustomerSupportAndCheckConstraints(
    DatabaseExecutor database,
  ) async {
    // 1. Sanitize existing product rows that violate CHECK constraints
    await database.execute(
      'UPDATE products SET current_stock = 0 WHERE current_stock < 0',
    );
    await database.execute(
      'UPDATE products SET avg_cost_price = 0 WHERE avg_cost_price < 0',
    );
    await database.execute(
      'UPDATE products SET selling_price = 0 WHERE selling_price < 0',
    );
    await database.execute(
      'UPDATE products SET min_stock_alert = 0 WHERE min_stock_alert < 0',
    );
    await database.execute(
      'UPDATE products SET latest_purchase_price = 0 WHERE latest_purchase_price < 0',
    );

    // 2. Re-create products table with CHECK constraints
    await database.execute('PRAGMA foreign_keys = OFF');
    await database.execute('''
      CREATE TABLE products_new (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        category_id INTEGER,
        name TEXT NOT NULL,
        barcode TEXT,
        unit TEXT NOT NULL,
        current_stock REAL NOT NULL DEFAULT 0 CHECK (current_stock >= 0),
        avg_cost_price INTEGER NOT NULL DEFAULT 0 CHECK (avg_cost_price >= 0),
        selling_price INTEGER NOT NULL DEFAULT 0 CHECK (selling_price >= 0),
        min_stock_alert REAL NOT NULL DEFAULT 0 CHECK (min_stock_alert >= 0),
        latest_purchase_price INTEGER NOT NULL DEFAULT 0 CHECK (latest_purchase_price >= 0),
        is_active INTEGER NOT NULL DEFAULT 1,
        created_at TEXT NOT NULL,
        FOREIGN KEY (category_id) REFERENCES categories (id)
      )
    ''');

    await database.execute('''
      INSERT INTO products_new (
        id, category_id, name, barcode, unit, current_stock, avg_cost_price,
        selling_price, min_stock_alert, latest_purchase_price, is_active, created_at
      )
      SELECT
        id, category_id, name, barcode, unit, current_stock, avg_cost_price,
        selling_price, min_stock_alert, latest_purchase_price, is_active, created_at
      FROM products
    ''');

    await database.execute('DROP TABLE products');
    await database.execute('ALTER TABLE products_new RENAME TO products');
    await database.execute(
      'CREATE INDEX IF NOT EXISTS idx_products_name ON products (name)',
    );
    await database.execute(
      'CREATE INDEX IF NOT EXISTS idx_products_barcode ON products (barcode)',
    );
    await database.execute('PRAGMA foreign_keys = ON');

    // 3. Add customer fields & personal discount column to sales table
    try {
      await database.execute('ALTER TABLE sales ADD COLUMN customer_name TEXT');
    } catch (_) {}
    try {
      await database.execute('ALTER TABLE sales ADD COLUMN customer_phone TEXT');
    } catch (_) {}
    try {
      await database.execute(
        'ALTER TABLE sales ADD COLUMN is_personal_discount INTEGER NOT NULL DEFAULT 0',
      );
    } catch (_) {}

    // 4. Create customer_suggestions table for requested items
    await database.execute('''
      CREATE TABLE IF NOT EXISTS customer_suggestions (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        item_name TEXT NOT NULL,
        customer_name TEXT,
        customer_phone TEXT,
        notes TEXT,
        is_fulfilled INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');

    // 5. Create customer_khata_payments table for Udhaar repayments
    await database.execute('''
      CREATE TABLE IF NOT EXISTS customer_khata_payments (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        customer_name TEXT NOT NULL,
        amount INTEGER NOT NULL CHECK (amount > 0),
        payment_date TEXT NOT NULL,
        notes TEXT,
        created_at TEXT NOT NULL
      )
    ''');
  }
}
