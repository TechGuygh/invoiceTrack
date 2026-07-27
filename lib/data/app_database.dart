import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/customer.dart';
import '../models/invoice.dart';
import '../models/line_item.dart';
import '../models/product.dart';
import '../models/quotation.dart';
import '../utils/constants.dart';
import 'seed_data.dart';

/// Singleton SQLite access layer. All reads/writes go through this class.
class AppDatabase {
  AppDatabase._();

  static final AppDatabase instance = AppDatabase._();

  Database? _db;

  Future<Database> get database async {
    if (_db != null) return _db!;
    final dbDir = await getDatabasesPath();
    _db = await openDatabase(
      p.join(dbDir, 'invoice_tracker_gh.db'),
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _onCreate,
    );
    return _db!;
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE products (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        code TEXT NOT NULL,
        name TEXT NOT NULL,
        category TEXT NOT NULL DEFAULT 'Other',
        cost_price REAL NOT NULL DEFAULT 0,
        selling_price REAL NOT NULL DEFAULT 0,
        stock_qty INTEGER NOT NULL DEFAULT 0,
        reorder_level INTEGER NOT NULL DEFAULT 0,
        supplier TEXT NOT NULL DEFAULT '',
        notes TEXT NOT NULL DEFAULT ''
      )
    ''');
    await db.execute('''
      CREATE TABLE customers (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        phone TEXT NOT NULL DEFAULT '',
        email TEXT NOT NULL DEFAULT '',
        location TEXT NOT NULL DEFAULT '',
        type TEXT NOT NULL DEFAULT 'New',
        notes TEXT NOT NULL DEFAULT '',
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE invoices (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        number TEXT NOT NULL UNIQUE,
        customer_id INTEGER REFERENCES customers(id) ON DELETE SET NULL,
        customer_name TEXT NOT NULL,
        customer_phone TEXT NOT NULL DEFAULT '',
        date TEXT NOT NULL,
        due_date TEXT NOT NULL,
        vat_rate REAL NOT NULL DEFAULT 15,
        amount_paid REAL NOT NULL DEFAULT 0,
        payment_method TEXT,
        payment_date TEXT,
        notes TEXT NOT NULL DEFAULT ''
      )
    ''');
    await db.execute('''
      CREATE TABLE invoice_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        invoice_id INTEGER NOT NULL REFERENCES invoices(id) ON DELETE CASCADE,
        product_id INTEGER REFERENCES products(id) ON DELETE SET NULL,
        description TEXT NOT NULL,
        qty INTEGER NOT NULL DEFAULT 1,
        unit_price REAL NOT NULL DEFAULT 0,
        discount_percent REAL NOT NULL DEFAULT 0
      )
    ''');
    await db.execute('''
      CREATE TABLE quotations (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        number TEXT NOT NULL UNIQUE,
        customer_id INTEGER REFERENCES customers(id) ON DELETE SET NULL,
        customer_name TEXT NOT NULL,
        customer_phone TEXT NOT NULL DEFAULT '',
        date TEXT NOT NULL,
        valid_until TEXT NOT NULL,
        vat_rate REAL NOT NULL DEFAULT 15,
        status TEXT NOT NULL DEFAULT 'Pending',
        converted_invoice_number TEXT,
        notes TEXT NOT NULL DEFAULT ''
      )
    ''');
    await db.execute('''
      CREATE TABLE quotation_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        quotation_id INTEGER NOT NULL REFERENCES quotations(id) ON DELETE CASCADE,
        product_id INTEGER REFERENCES products(id) ON DELETE SET NULL,
        description TEXT NOT NULL,
        qty INTEGER NOT NULL DEFAULT 1,
        unit_price REAL NOT NULL DEFAULT 0,
        discount_percent REAL NOT NULL DEFAULT 0
      )
    ''');
    await db.execute('''
      CREATE TABLE settings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');

    final batch = db.batch();
    for (final product in SeedData.products) {
      final map = product.toMap()..remove('id');
      batch.insert('products', map);
    }
    SeedData.defaultSettings.forEach((key, value) {
      batch.insert('settings', {'key': key, 'value': value});
    });
    await batch.commit(noResult: true);
  }

  // ── Products ───────────────────────────────────────────────────────────

  Future<List<Product>> getProducts() async {
    final db = await database;
    final rows = await db.query('products', orderBy: 'code ASC');
    return rows.map(Product.fromMap).toList();
  }

  Future<int> insertProduct(Product product) async {
    final db = await database;
    final map = product.toMap()..remove('id');
    return db.insert('products', map);
  }

  Future<void> updateProduct(Product product) async {
    final db = await database;
    final map = product.toMap()..remove('id');
    await db.update('products', map, where: 'id = ?', whereArgs: [product.id]);
  }

  Future<void> deleteProduct(int id) async {
    final db = await database;
    await db.delete('products', where: 'id = ?', whereArgs: [id]);
  }

  Future<String> nextProductCode() async {
    final db = await database;
    final rows = await db.query('products', columns: ['code']);
    var maxNumber = 0;
    for (final row in rows) {
      final match = RegExp(r'(\d+)$').firstMatch(row['code'] as String? ?? '');
      if (match != null) {
        final value = int.tryParse(match.group(1)!) ?? 0;
        if (value > maxNumber) maxNumber = value;
      }
    }
    return 'LAP-${(maxNumber + 1).toString().padLeft(3, '0')}';
  }

  // ── Customers ──────────────────────────────────────────────────────────

  Future<List<Customer>> getCustomers() async {
    final db = await database;
    final rows = await db.query('customers', orderBy: 'name COLLATE NOCASE');
    return rows.map(Customer.fromMap).toList();
  }

  Future<int> insertCustomer(Customer customer) async {
    final db = await database;
    final map = customer.toMap()..remove('id');
    return db.insert('customers', map);
  }

  Future<void> updateCustomer(Customer customer) async {
    final db = await database;
    final map = customer.toMap()..remove('id');
    await db
        .update('customers', map, where: 'id = ?', whereArgs: [customer.id]);
  }

  Future<void> deleteCustomer(int id) async {
    final db = await database;
    await db.delete('customers', where: 'id = ?', whereArgs: [id]);
  }

  /// Lifetime invoice value (incl. VAT) per customer id.
  Future<Map<int, double>> getCustomerTotals() async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT i.customer_id AS cid,
             SUM((ii.qty * ii.unit_price)
                 * (1 - ii.discount_percent / 100.0)
                 * (1 + i.vat_rate / 100.0)) AS total
      FROM invoices i
      JOIN invoice_items ii ON ii.invoice_id = i.id
      WHERE i.customer_id IS NOT NULL
      GROUP BY i.customer_id
    ''');
    return {
      for (final row in rows)
        row['cid'] as int: (row['total'] as num?)?.toDouble() ?? 0,
    };
  }

  // ── Invoices ───────────────────────────────────────────────────────────

  Future<List<Invoice>> getInvoices() async {
    final db = await database;
    final rows = await db.query('invoices', orderBy: 'date DESC, id DESC');
    final itemRows = await db.query('invoice_items', orderBy: 'id ASC');
    final itemsByInvoice = <int, List<LineItem>>{};
    for (final row in itemRows) {
      itemsByInvoice
          .putIfAbsent(row['invoice_id'] as int, () => [])
          .add(LineItem.fromMap(row));
    }
    return rows
        .map((row) =>
            Invoice.fromMap(row, itemsByInvoice[row['id'] as int] ?? []))
        .toList();
  }

  /// Inserts the invoice with its items and decrements stock for
  /// catalog-linked lines, all in one transaction. References to customers
  /// or products that no longer exist are stored as NULL so a stale UI
  /// state can never violate foreign keys.
  Future<int> insertInvoice(Invoice invoice) async {
    final db = await database;
    return db.transaction((txn) async {
      final map = invoice.toMap()..remove('id');
      map['customer_id'] = await _existingCustomerId(txn, invoice.customerId);
      final invoiceId = await txn.insert('invoices', map);
      for (final item in invoice.items) {
        final productId = await _existingProductId(txn, item.productId);
        final itemMap = item.toMap('invoice_id', invoiceId)..remove('id');
        itemMap['product_id'] = productId;
        await txn.insert('invoice_items', itemMap);
        if (productId != null) {
          await txn.rawUpdate(
            'UPDATE products SET stock_qty = stock_qty - ? WHERE id = ?',
            [item.qty, productId],
          );
        }
      }
      return invoiceId;
    });
  }

  /// Restores stock from the old items, then applies the new ones.
  Future<void> updateInvoice(Invoice invoice) async {
    final db = await database;
    await db.transaction((txn) async {
      final oldItems = await txn.query(
        'invoice_items',
        where: 'invoice_id = ?',
        whereArgs: [invoice.id],
      );
      for (final row in oldItems) {
        final productId = row['product_id'] as int?;
        if (productId != null) {
          await txn.rawUpdate(
            'UPDATE products SET stock_qty = stock_qty + ? WHERE id = ?',
            [row['qty'], productId],
          );
        }
      }
      await txn.delete('invoice_items',
          where: 'invoice_id = ?', whereArgs: [invoice.id]);
      final map = invoice.toMap()..remove('id');
      map['customer_id'] = await _existingCustomerId(txn, invoice.customerId);
      await txn
          .update('invoices', map, where: 'id = ?', whereArgs: [invoice.id]);
      for (final item in invoice.items) {
        final productId = await _existingProductId(txn, item.productId);
        final itemMap = item.toMap('invoice_id', invoice.id!)..remove('id');
        itemMap['product_id'] = productId;
        await txn.insert('invoice_items', itemMap);
        if (productId != null) {
          await txn.rawUpdate(
            'UPDATE products SET stock_qty = stock_qty - ? WHERE id = ?',
            [item.qty, productId],
          );
        }
      }
    });
  }

  Future<void> deleteInvoice(Invoice invoice) async {
    final db = await database;
    await db.transaction((txn) async {
      for (final item in invoice.items) {
        if (item.productId != null) {
          await txn.rawUpdate(
            'UPDATE products SET stock_qty = stock_qty + ? WHERE id = ?',
            [item.qty, item.productId],
          );
        }
      }
      await txn.delete('invoice_items',
          where: 'invoice_id = ?', whereArgs: [invoice.id]);
      await txn.delete('invoices', where: 'id = ?', whereArgs: [invoice.id]);
    });
  }

  Future<String> nextInvoiceNumber() => _nextDocumentNumber('invoices', 'INV');

  // ── Quotations ─────────────────────────────────────────────────────────

  Future<List<Quotation>> getQuotations() async {
    final db = await database;
    final rows = await db.query('quotations', orderBy: 'date DESC, id DESC');
    final itemRows = await db.query('quotation_items', orderBy: 'id ASC');
    final itemsByQuotation = <int, List<LineItem>>{};
    for (final row in itemRows) {
      itemsByQuotation
          .putIfAbsent(row['quotation_id'] as int, () => [])
          .add(LineItem.fromMap(row));
    }
    return rows
        .map((row) =>
            Quotation.fromMap(row, itemsByQuotation[row['id'] as int] ?? []))
        .toList();
  }

  Future<int> insertQuotation(Quotation quotation) async {
    final db = await database;
    return db.transaction((txn) async {
      final map = quotation.toMap()..remove('id');
      map['customer_id'] =
          await _existingCustomerId(txn, quotation.customerId);
      final quotationId = await txn.insert('quotations', map);
      for (final item in quotation.items) {
        final itemMap = item.toMap('quotation_id', quotationId)..remove('id');
        itemMap['product_id'] = await _existingProductId(txn, item.productId);
        await txn.insert('quotation_items', itemMap);
      }
      return quotationId;
    });
  }

  Future<void> updateQuotation(Quotation quotation) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('quotation_items',
          where: 'quotation_id = ?', whereArgs: [quotation.id]);
      final map = quotation.toMap()..remove('id');
      map['customer_id'] =
          await _existingCustomerId(txn, quotation.customerId);
      await txn.update('quotations', map,
          where: 'id = ?', whereArgs: [quotation.id]);
      for (final item in quotation.items) {
        final itemMap = item.toMap('quotation_id', quotation.id!)
          ..remove('id');
        itemMap['product_id'] = await _existingProductId(txn, item.productId);
        await txn.insert('quotation_items', itemMap);
      }
    });
  }

  Future<void> deleteQuotation(int id) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('quotation_items',
          where: 'quotation_id = ?', whereArgs: [id]);
      await txn.delete('quotations', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<String> nextQuotationNumber() =>
      _nextDocumentNumber('quotations', 'QUO');

  /// Atomically converts a quotation into a new invoice:
  /// number generation, invoice + item inserts, stock decrements, and the
  /// quotation's Accepted/converted flags all happen in one transaction, so
  /// a failure at any point leaves the database untouched.
  ///
  /// Returns the id of the new invoice. Throws [StateError] if the
  /// quotation no longer exists or was already converted.
  Future<int> convertQuotationToInvoice(Quotation quotation) async {
    final db = await database;
    return db.transaction((txn) async {
      final quoteRows = await txn.query(
        'quotations',
        where: 'id = ?',
        whereArgs: [quotation.id],
        limit: 1,
      );
      if (quoteRows.isEmpty) {
        throw StateError('This quotation no longer exists.');
      }
      final alreadyConverted =
          quoteRows.first['converted_invoice_number'] as String?;
      if (alreadyConverted != null && alreadyConverted.isNotEmpty) {
        throw StateError('Already converted to $alreadyConverted.');
      }

      final number = await _nextDocumentNumber('invoices', 'INV', txn);
      final now = DateTime.now();
      final invoice = Invoice(
        number: number,
        customerId: await _existingCustomerId(txn, quotation.customerId),
        customerName: quotation.customerName,
        customerPhone: quotation.customerPhone,
        date: now,
        dueDate: now.add(const Duration(days: 14)),
        vatRate: quotation.vatRate,
        notes: 'From quotation ${quotation.number}',
      );
      final map = invoice.toMap()..remove('id');
      final invoiceId = await txn.insert('invoices', map);

      final itemRows = await txn.query(
        'quotation_items',
        where: 'quotation_id = ?',
        whereArgs: [quotation.id],
        orderBy: 'id ASC',
      );
      for (final row in itemRows) {
        final item = LineItem.fromMap(row);
        final productId = await _existingProductId(txn, item.productId);
        final itemMap = item.toMap('invoice_id', invoiceId)..remove('id');
        itemMap['product_id'] = productId;
        await txn.insert('invoice_items', itemMap);
        if (productId != null) {
          await txn.rawUpdate(
            'UPDATE products SET stock_qty = stock_qty - ? WHERE id = ?',
            [item.qty, productId],
          );
        }
      }

      await txn.update(
        'quotations',
        {
          'status': AppConst.quoteAccepted,
          'converted_invoice_number': number,
        },
        where: 'id = ?',
        whereArgs: [quotation.id],
      );
      return invoiceId;
    });
  }

  Future<String> _nextDocumentNumber(String table, String prefix,
      [DatabaseExecutor? executor]) async {
    final db = executor ?? await database;
    final rows = await db.query(table, columns: ['number']);
    var maxNumber = 0;
    for (final row in rows) {
      final match =
          RegExp(r'(\d+)$').firstMatch(row['number'] as String? ?? '');
      if (match != null) {
        final value = int.tryParse(match.group(1)!) ?? 0;
        if (value > maxNumber) maxNumber = value;
      }
    }
    return '$prefix-${(maxNumber + 1).toString().padLeft(3, '0')}';
  }

  /// Returns [id] if that customer still exists, otherwise null.
  Future<int?> _existingCustomerId(DatabaseExecutor txn, int? id) async {
    if (id == null) return null;
    final rows = await txn.query('customers',
        columns: ['id'], where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : id;
  }

  /// Returns [id] if that product still exists, otherwise null.
  Future<int?> _existingProductId(DatabaseExecutor txn, int? id) async {
    if (id == null) return null;
    final rows = await txn.query('products',
        columns: ['id'], where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : id;
  }

  // ── Settings ───────────────────────────────────────────────────────────

  Future<Map<String, String>> getSettings() async {
    final db = await database;
    final rows = await db.query('settings');
    return {
      for (final row in rows)
        row['key'] as String: row['value'] as String? ?? '',
    };
  }

  Future<void> setSettings(Map<String, String> values) async {
    final db = await database;
    final batch = db.batch();
    values.forEach((key, value) {
      batch.insert(
        'settings',
        {'key': key, 'value': value},
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    });
    await batch.commit(noResult: true);
  }

  // ── Sample data & maintenance ──────────────────────────────────────────

  /// Loads the sample customers, invoices, and quotations from the original
  /// spreadsheet so a new user can explore the app with realistic data.
  Future<void> loadSampleData() async {
    final customerIds = <String, int>{};
    for (final customer in SeedData.sampleCustomers) {
      final id = await insertCustomer(customer);
      customerIds[customer.name] = id;
    }

    final products = await getProducts();
    int? productIdByCode(String code) {
      for (final product in products) {
        if (product.code == code) return product.id;
      }
      return null;
    }

    final year = DateTime.now().year;
    final invNumberBase = await _sampleSafeStart('invoices');
    final quoNumberBase = await _sampleSafeStart('quotations');

    final invoices = [
      Invoice(
        number: 'INV-${(invNumberBase + 1).toString().padLeft(3, '0')}',
        customerId: customerIds['Kofi Mensah'],
        customerName: 'Kofi Mensah',
        customerPhone: '0244123456',
        date: DateTime(year, 7, 1),
        dueDate: DateTime(year, 7, 15),
        vatRate: 15,
        amountPaid: 276.00,
        paymentMethod: 'Mobile Money (MoMo)',
        paymentDate: DateTime(year, 7, 1),
        items: [
          LineItem(
            productId: productIdByCode('LAP-001'),
            description: 'Laptop Cooling Pad (USB)',
            qty: 2,
            unitPrice: 120.00,
          ),
        ],
      ),
      Invoice(
        number: 'INV-${(invNumberBase + 2).toString().padLeft(3, '0')}',
        customerId: customerIds['Ama Owusu'],
        customerName: 'Ama Owusu',
        customerPhone: '0277654321',
        date: DateTime(year, 7, 5),
        dueDate: DateTime(year, 7, 19),
        vatRate: 15,
        notes: 'Follow up on payment',
        items: [
          LineItem(
            productId: productIdByCode('LAP-003'),
            description: 'USB-C Hub 7-in-1 (100W PD)',
            qty: 1,
            unitPrice: 350.00,
            discountPercent: 5,
          ),
        ],
      ),
      Invoice(
        number: 'INV-${(invNumberBase + 3).toString().padLeft(3, '0')}',
        customerId: customerIds['Kwame Asante'],
        customerName: 'Kwame Asante',
        customerPhone: '0201987654',
        date: DateTime(year, 7, 10),
        dueDate: DateTime(year, 7, 10),
        vatRate: 15,
        amountPaid: 200.00,
        paymentMethod: 'Cash',
        paymentDate: DateTime(year, 7, 10),
        notes: 'Balance due end of month',
        items: [
          LineItem(
            productId: productIdByCode('LAP-008'),
            description: 'Laptop Bag 15.6" (Waterproof)',
            qty: 3,
            unitPrice: 180.00,
            discountPercent: 10,
          ),
        ],
      ),
    ];
    for (final invoice in invoices) {
      await insertInvoice(invoice);
    }

    final quotations = [
      Quotation(
        number: 'QUO-${(quoNumberBase + 1).toString().padLeft(3, '0')}',
        customerId: customerIds['Abena Frimpong'],
        customerName: 'Abena Frimpong',
        customerPhone: '0554321987',
        date: DateTime(year, 6, 28),
        validUntil: DateTime(year, 7, 12),
        vatRate: 15,
        status: AppConst.quoteAccepted,
        convertedInvoiceNumber:
            'INV-${(invNumberBase + 1).toString().padLeft(3, '0')}',
        notes: 'Customer confirmed order',
        items: [
          const LineItem(
            description: 'Wireless Mouse + Keyboard Combo',
            qty: 1,
            unitPrice: 420.00,
          ),
        ],
      ),
      Quotation(
        number: 'QUO-${(quoNumberBase + 2).toString().padLeft(3, '0')}',
        customerId: customerIds['Yaw Darko'],
        customerName: 'Yaw Darko',
        customerPhone: '0242556789',
        date: DateTime(year, 7, 2),
        validUntil: DateTime(year, 7, 16),
        vatRate: 15,
        notes: 'Awaiting customer response',
        items: [
          const LineItem(
            description: 'HDMI Cable 2m + Laptop Stand (Adjustable)',
            qty: 2,
            unitPrice: 95.00,
          ),
        ],
      ),
      Quotation(
        number: 'QUO-${(quoNumberBase + 3).toString().padLeft(3, '0')}',
        customerId: customerIds['Efua Boateng'],
        customerName: 'Efua Boateng',
        customerPhone: '0266112233',
        date: DateTime(year, 7, 8),
        validUntil: DateTime(year, 7, 22),
        vatRate: 15,
        status: AppConst.quoteRejected,
        notes: 'Customer found cheaper elsewhere',
        items: [
          LineItem(
            productId: productIdByCode('LAP-010'),
            description: 'Screen Protector 14" (Anti-glare)',
            qty: 5,
            unitPrice: 55.00,
          ),
        ],
      ),
    ];
    for (final quotation in quotations) {
      await insertQuotation(quotation);
    }
  }

  Future<int> _sampleSafeStart(String table) async {
    final db = await database;
    final rows = await db.query(table, columns: ['number']);
    var maxNumber = 0;
    for (final row in rows) {
      final match =
          RegExp(r'(\d+)$').firstMatch(row['number'] as String? ?? '');
      if (match != null) {
        final value = int.tryParse(match.group(1)!) ?? 0;
        if (value > maxNumber) maxNumber = value;
      }
    }
    return maxNumber;
  }

  /// Deletes all invoices, quotations, and customers.
  /// Products and settings are kept; stock sold on the deleted invoices is
  /// returned to the shelves (mirroring what deleting each invoice
  /// individually would do).
  Future<void> clearBusinessData() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.rawUpdate('''
        UPDATE products SET stock_qty = stock_qty + (
          SELECT COALESCE(SUM(ii.qty), 0)
          FROM invoice_items ii
          WHERE ii.product_id = products.id
        )
      ''');
      await txn.delete('invoice_items');
      await txn.delete('invoices');
      await txn.delete('quotation_items');
      await txn.delete('quotations');
      await txn.delete('customers');
    });
  }
}
