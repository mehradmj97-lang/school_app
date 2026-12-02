
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class OfflineDb {
  OfflineDb._();

  static final OfflineDb instance = OfflineDb._();
  Database? _db;

  Future<Database> get db async {
    if (_db != null) return _db!;

    final path = p.join(
      await getDatabasesPath(),
      'sarchahan_school_offline.db',
    );

    _db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE classes(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL UNIQUE
          )
        ''');

        await db.execute('''
          CREATE TABLE students(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            code TEXT,
            class_id INTEGER,
            FOREIGN KEY(class_id) REFERENCES classes(id)
          )
        ''');

        await db.execute('''
          CREATE TABLE grades(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            student_id INTEGER NOT NULL,
            subject TEXT NOT NULL,
            score REAL NOT NULL,
            term TEXT,
            date TEXT,
            FOREIGN KEY(student_id) REFERENCES students(id)
          )
        ''');

        await db.execute('''
          CREATE TABLE attendance(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            student_id INTEGER NOT NULL,
            date TEXT NOT NULL,
            status TEXT NOT NULL,
            note TEXT,
            FOREIGN KEY(student_id) REFERENCES students(id)
          )
        ''');
      },
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys=ON');
      },
    );

    return _db!;
  }

  // دریافت اطلاعات

  Future<List<Map<String, Object?>>> classes() async {
    return (await db).query('classes', orderBy: 'name');
  }

  Future<List<Map<String, Object?>>> students() async {
    return (await db).rawQuery('''
      SELECT students.*, classes.name AS class_name
      FROM students
      LEFT JOIN classes ON classes.id = students.class_id
      ORDER BY students.name
    ''');
  }

  Future<List<Map<String, Object?>>> grades() async {
    return (await db).rawQuery('''
      SELECT grades.*, students.name AS student_name
      FROM grades
      JOIN students ON students.id = grades.student_id
      ORDER BY grades.id DESC
    ''');
  }

  Future<List<Map<String, Object?>>> attendance() async {
    return (await db).rawQuery('''
      SELECT attendance.*, students.name AS student_name
      FROM attendance
      JOIN students ON students.id = attendance.student_id
      ORDER BY attendance.id DESC
    ''');
  }

  // افزودن اطلاعات

  Future<int> addClass(String name) async {
    return (await db).insert(
      'classes',
      {'name': name},
      conflictAlgorithm: ConflictAlgorithm.abort,
    );
  }

  Future<int> addStudent(
    String name,
    String code,
    int? classId,
  ) async {
    return (await db).insert('students', {
      'name': name,
      'code': code,
      'class_id': classId,
    });
  }

  Future<int> addGrade(
    int studentId,
    String subject,
    double score,
    String term,
  ) async {
    return (await db).insert('grades', {
      'student_id': studentId,
      'subject': subject,
      'score': score,
      'term': term,
      'date': DateTime.now().toIso8601String().substring(0, 10),
    });
  }

  Future<int> addAttendance(
    int studentId,
    String status,
    String note,
  ) async {
    return (await db).insert('attendance', {
      'student_id': studentId,
      'date': DateTime.now().toIso8601String().substring(0, 10),
      'status': status,
      'note': note,
    });
  }

  // ویرایش اطلاعات

  Future<int> updateStudent(
    int id,
    String name,
    String code,
    int? classId,
  ) async {
    return (await db).update(
      'students',
      {
        'name': name,
        'code': code,
        'class_id': classId,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> updateClass(int id, String name) async {
    return (await db).update(
      'classes',
      {'name': name},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> updateGrade(
    int id,
    int studentId,
    String subject,
    double score,
    String term,
  ) async {
    return (await db).update(
      'grades',
      {
        'student_id': studentId,
        'subject': subject,
        'score': score,
        'term': term,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<int> updateAttendance(
    int id,
    int studentId,
    String status,
    String note,
  ) async {
    return (await db).update(
      'attendance',
      {
        'student_id': studentId,
        'status': status,
        'note': note,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // حذف اطلاعات

  Future<int> delete(String table, int id) async {
    const allowedTables = {
      'classes',
      'students',
      'grades',
      'attendance',
    };

    if (!allowedTables.contains(table)) {
      throw ArgumentError('نام جدول نامعتبر است');
    }

    return (await db).delete(
      table,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // آمار

  Future<Map<String, int>> counts() async {
    final d = await db;

    Future<int> count(String table) async {
      return Sqflite.firstIntValue(
            await d.rawQuery('SELECT COUNT(*) FROM $table'),
          ) ??
          0;
    }

    return {
      'students': await count('students'),
      'classes': await count('classes'),
      'grades': await count('grades'),
      'attendance': await count('attendance'),
    };
  }
}
