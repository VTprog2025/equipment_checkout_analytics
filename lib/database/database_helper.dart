
import 'package:sqflite/sqflite.dart';

class DatabaseHelper {
  static Database? _database;

  static Future<Database> get database async {
    if (_database != null) return _database!;

    _database = await openDatabase(
      'university_equipment_v1.db',
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE equipment (
            equipment_id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL CHECK(length(trim(name)) > 0),
            category TEXT NOT NULL CHECK(
              category IN ('Laptop', 'Camera', 'Tablet', 'Other')
            ),
            condition TEXT NOT NULL CHECK(
              condition IN ('Excellent', 'Good', 'Fair', 'Damaged')
            )
          )
        ''');

        await db.execute('''
          CREATE TABLE borrowers (
            borrower_id INTEGER PRIMARY KEY AUTOINCREMENT,
            full_name TEXT NOT NULL CHECK(length(trim(full_name)) > 0),
            email TEXT NOT NULL CHECK(length(trim(email)) > 0),
            department TEXT NOT NULL CHECK(length(trim(department)) > 0)
          )
        ''');

        await db.execute('''
          CREATE TABLE checkouts (
            checkout_id INTEGER PRIMARY KEY AUTOINCREMENT,
            equipment_id INTEGER NOT NULL,
            borrower_id INTEGER NOT NULL,
            checkout_date TEXT NOT NULL,
            due_date TEXT NOT NULL,
            return_date TEXT,
            FOREIGN KEY (equipment_id)
              REFERENCES equipment(equipment_id) ON DELETE RESTRICT,
            FOREIGN KEY (borrower_id)
              REFERENCES borrowers(borrower_id) ON DELETE RESTRICT,
            CHECK(due_date > checkout_date),
            CHECK(return_date IS NULL OR return_date >= checkout_date)
          )
        ''');

        await db.execute('''
          CREATE UNIQUE INDEX one_active_checkout
          ON checkouts(equipment_id)
          WHERE return_date IS NULL
        ''');
      },
    );

    return _database!;
  }

  static String dateString(DateTime date) {
    final year = date.year.toString().padLeft(4, '0');
    final month = date.month.toString().padLeft(2, '0');
    final day = date.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }

  static void validateBorrower(
      String name,
      String email,
      String department,
      ) {
    if (name.trim().isEmpty ||
        email.trim().isEmpty ||
        department.trim().isEmpty) {
      throw Exception('All borrower fields are required.');
    }

    final pattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    if (!pattern.hasMatch(email.trim())) {
      throw Exception('Enter a valid email address.');
    }
  }

  static void validateEquipment(
      String name,
      String category,
      String condition,
      ) {
    if (name.trim().isEmpty) {
      throw Exception('Equipment name is required.');
    }

    if (!['Laptop', 'Camera', 'Tablet', 'Other']
        .contains(category)) {
      throw Exception('Invalid equipment category.');
    }

    if (!['Excellent', 'Good', 'Fair', 'Damaged']
        .contains(condition)) {
      throw Exception('Invalid equipment condition.');
    }
  }

  // EQUIPMENT

  static Future<int> addEquipment(
      String name,
      String category,
      String condition,
      ) async {
    validateEquipment(name, category, condition);
    final db = await database;

    return db.insert('equipment', {
      'name': name.trim(),
      'category': category,
      'condition': condition,
    });
  }

  static Future<List<Map<String, Object?>>> getEquipment() async {
    final db = await database;

    return db.rawQuery('''
      SELECT e.*,
        CASE WHEN EXISTS (
          SELECT 1 FROM checkouts c
          WHERE c.equipment_id = e.equipment_id
            AND c.return_date IS NULL
        ) THEN 'Checked Out' ELSE 'Available' END AS availability
      FROM equipment e
      ORDER BY e.name ASC
    ''');
  }

  static Future<int> updateEquipment(
      int id,
      String name,
      String category,
      String condition,
      ) async {
    validateEquipment(name, category, condition);
    final db = await database;

    return db.update(
      'equipment',
      {
        'name': name.trim(),
        'category': category,
        'condition': condition,
      },
      where: 'equipment_id = ?',
      whereArgs: [id],
    );
  }

  static Future<int> deleteEquipment(int id) async {
    final db = await database;

    return db.transaction((txn) async {
      final history = await txn.query(
        'checkouts',
        columns: ['checkout_id'],
        where: 'equipment_id = ?',
        whereArgs: [id],
        limit: 1,
      );

      if (history.isNotEmpty) {
        throw Exception(
          'Cannot delete equipment with checkout history.',
        );
      }

      return txn.delete(
        'equipment',
        where: 'equipment_id = ?',
        whereArgs: [id],
      );
    });
  }

  // BORROWERS

  static Future<int> addBorrower(
      String name,
      String email,
      String department,
      ) async {
    validateBorrower(name, email, department);
    final db = await database;

    return db.insert('borrowers', {
      'full_name': name.trim(),
      'email': email.trim(),
      'department': department.trim(),
    });
  }

  static Future<List<Map<String, Object?>>> getBorrowers() async {
    final db = await database;

    return db.rawQuery('''
      SELECT b.*,
        (SELECT COUNT(*) FROM checkouts c
         WHERE c.borrower_id = b.borrower_id
           AND c.return_date IS NULL) AS active_count
      FROM borrowers b
      ORDER BY b.full_name ASC
    ''');
  }

  static Future<int> updateBorrower(
      int id,
      String name,
      String email,
      String department,
      ) async {
    validateBorrower(name, email, department);
    final db = await database;

    return db.update(
      'borrowers',
      {
        'full_name': name.trim(),
        'email': email.trim(),
        'department': department.trim(),
      },
      where: 'borrower_id = ?',
      whereArgs: [id],
    );
  }

  static Future<int> deleteBorrower(int id) async {
    final db = await database;

    return db.transaction((txn) async {
      final history = await txn.query(
        'checkouts',
        columns: ['checkout_id'],
        where: 'borrower_id = ?',
        whereArgs: [id],
        limit: 1,
      );

      if (history.isNotEmpty) {
        throw Exception(
          'Cannot delete borrower with checkout history.',
        );
      }

      return txn.delete(
        'borrowers',
        where: 'borrower_id = ?',
        whereArgs: [id],
      );
    });
  }

  // CHECKOUTS

  static Future<int> createCheckout(
      int equipmentId,
      int borrowerId,
      DateTime checkoutDate,
      DateTime dueDate,
      ) async {
    final start = dateString(checkoutDate);
    final due = dateString(dueDate);

    if (due.compareTo(start) <= 0) {
      throw Exception('Due date must be after checkout date.');
    }

    final db = await database;

    return db.transaction((txn) async {
      final equipment = await txn.query(
        'equipment',
        where: 'equipment_id = ?',
        whereArgs: [equipmentId],
      );

      final borrowers = await txn.query(
        'borrowers',
        where: 'borrower_id = ?',
        whereArgs: [borrowerId],
      );

      if (equipment.isEmpty || borrowers.isEmpty) {
        throw Exception('Select valid equipment and borrower.');
      }

      final active = await txn.query(
        'checkouts',
        where: 'equipment_id = ? AND return_date IS NULL',
        whereArgs: [equipmentId],
        limit: 1,
      );

      if (active.isNotEmpty) {
        throw Exception('Equipment is already checked out.');
      }

      return txn.insert('checkouts', {
        'equipment_id': equipmentId,
        'borrower_id': borrowerId,
        'checkout_date': start,
        'due_date': due,
        'return_date': null,
      });
    });
  }

  static Future<int> returnEquipment(int checkoutId) async {
    final db = await database;

    return db.transaction((txn) async {
      final records = await txn.query(
        'checkouts',
        where: 'checkout_id = ?',
        whereArgs: [checkoutId],
      );

      if (records.isEmpty) {
        throw Exception('Checkout record not found.');
      }

      if (records.first['return_date'] != null) {
        throw Exception('Equipment has already been returned.');
      }

      final today = dateString(DateTime.now());
      final start = records.first['checkout_date'] as String;

      if (today.compareTo(start) < 0) {
        throw Exception(
          'Return date cannot be before checkout date.',
        );
      }

      return txn.update(
        'checkouts',
        {'return_date': today},
        where: 'checkout_id = ? AND return_date IS NULL',
        whereArgs: [checkoutId],
      );
    });
  }

  // HISTORY

  static Future<List<Map<String, Object?>>> getHistory({
    int? borrowerId,
  }) async {
    final db = await database;
    final today = dateString(DateTime.now());

    return db.rawQuery('''
      SELECT c.*,
        e.name AS equipment_name,
        b.full_name AS borrower_name,
        CASE
          WHEN c.return_date IS NOT NULL THEN 'Returned'
          WHEN c.due_date < ? THEN 'Overdue'
          ELSE 'Active'
        END AS status
      FROM checkouts c
      JOIN equipment e ON e.equipment_id = c.equipment_id
      JOIN borrowers b ON b.borrower_id = c.borrower_id
      WHERE (? IS NULL OR c.borrower_id = ?)
      ORDER BY c.checkout_date DESC, c.checkout_id DESC
    ''', [today, borrowerId, borrowerId]);
  }

  // ANALYTICS

  static Future<Map<String, int>> getAnalyticsSummary() async {
    final db = await database;
    final today = dateString(DateTime.now());

    final results = await db.rawQuery('''
      SELECT
        (SELECT COUNT(*) FROM equipment) AS total,
        (SELECT COUNT(*) FROM checkouts
          WHERE return_date IS NULL) AS active,
        (SELECT COUNT(*) FROM checkouts
          WHERE return_date IS NULL
          AND due_date < ?) AS overdue
    ''', [today]);

    final total = results.first['total'] as int;
    final active = results.first['active'] as int;
    final overdue = results.first['overdue'] as int;

    return {
      'total': total,
      'available': total - active,
      'active': active,
      'overdue': overdue,
    };
  }

  static Future<Map<String, int>> getEquipmentDistribution() async {
    final db = await database;

    final results = await db.rawQuery('''
      SELECT category, COUNT(*) AS total
      FROM equipment
      GROUP BY category
    ''');

    final distribution = <String, int>{
      'Laptop': 0,
      'Camera': 0,
      'Tablet': 0,
      'Other': 0,
    };

    for (final row in results) {
      distribution[row['category'] as String] =
      row['total'] as int;
    }

    return distribution;
  }

  static Future<Map<String, int>> getMonthlyCheckouts(
      int months,
      ) async {
    if (![3, 6, 12].contains(months)) {
      throw ArgumentError('Reporting period must be 3, 6, or 12 months.');
    }

    final db = await database;
    final now = DateTime.now();

    final start = DateTime(
      now.year,
      now.month - months + 1,
      1,
    );

    final end = DateTime(now.year, now.month + 1, 1);

    final results = await db.rawQuery('''
      SELECT substr(checkout_date, 1, 7) AS month,
        COUNT(*) AS total
      FROM checkouts
      WHERE checkout_date >= ?
        AND checkout_date < ?
      GROUP BY substr(checkout_date, 1, 7)
      ORDER BY month
    ''', [dateString(start), dateString(end)]);

    final activity = <String, int>{};

    for (int i = 0; i < months; i++) {
      final month = DateTime(
        start.year,
        start.month + i,
        1,
      );

      activity[dateString(month).substring(0, 7)] = 0;
    }

    for (final row in results) {
      activity[row['month'] as String] =
      row['total'] as int;
    }

    return activity;
  }
}
