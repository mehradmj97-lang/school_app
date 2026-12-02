import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class OfflineDb {
  OfflineDb._();
  static final OfflineDb instance = OfflineDb._();
  Database? _db;

  Future<Database> get db async {
    if (_db != null) return _db!;
    final path = p.join(await getDatabasesPath(), 'sarchahan_school_offline.db');
    _db = await openDatabase(path, version: 1, onCreate: (db, version) async {
      await db.execute('CREATE TABLE classes(id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL UNIQUE)');
      await db.execute('CREATE TABLE students(id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, code TEXT, class_id INTEGER, FOREIGN KEY(class_id) REFERENCES classes(id))');
      await db.execute('CREATE TABLE grades(id INTEGER PRIMARY KEY AUTOINCREMENT, student_id INTEGER NOT NULL, subject TEXT NOT NULL, score REAL NOT NULL, term TEXT, date TEXT, FOREIGN KEY(student_id) REFERENCES students(id))');
      await db.execute('CREATE TABLE attendance(id INTEGER PRIMARY KEY AUTOINCREMENT, student_id INTEGER NOT NULL, date TEXT NOT NULL, status TEXT NOT NULL, note TEXT, FOREIGN KEY(student_id) REFERENCES students(id))');
    }, onConfigure: (db) async { await db.execute('PRAGMA foreign_keys=ON'); });
    return _db!;
  }

  Future<List<Map<String,Object?>>> classes() async => (await db).query('classes', orderBy: 'name');
  Future<List<Map<String,Object?>>> students() async => (await db).rawQuery('SELECT students.*, classes.name AS class_name FROM students LEFT JOIN classes ON classes.id=students.class_id ORDER BY students.name');
  Future<List<Map<String,Object?>>> grades() async => (await db).rawQuery('SELECT grades.*, students.name AS student_name FROM grades JOIN students ON students.id=grades.student_id ORDER BY grades.id DESC');
  Future<List<Map<String,Object?>>> attendance() async => (await db).rawQuery('SELECT attendance.*, students.name AS student_name FROM attendance JOIN students ON students.id=attendance.student_id ORDER BY attendance.id DESC');
  Future<int> addClass(String name) async => (await db).insert('classes', {'name':name}, conflictAlgorithm: ConflictAlgorithm.abort);
  Future<int> addStudent(String name, String code, int? classId) async => (await db).insert('students', {'name':name,'code':code,'class_id':classId});
  Future<int> updateStudent(
  int id,
  String name,
  String code,
  int? classId,
) async =>
    (await db).update(
      'students',
      {
        'name': name,
        'code': code,
        'class_id': classId,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  Future<int> addGrade(int studentId, String subject, double score, String term) async => (await db).insert('grades', {'student_id':studentId,'subject':subject,'score':score,'term':term,'date':DateTime.now().toIso8601String().substring(0,10)});
  Future<int> addAttendance(int studentId, String status, String note) async => (await db).insert('attendance', {'student_id':studentId,'date':DateTime.now().toIso8601String().substring(0,10),'status':status,'note':note});
  Future<int> delete(String table, int id) async => (await db).delete(table, where:'id=?', whereArgs:[id]);
  Future<Map<String,int>> counts() async { final d=await db; Future<int> c(String t) async => Sqflite.firstIntValue(await d.rawQuery('SELECT COUNT(*) FROM $t')) ?? 0; return {'students':await c('students'),'classes':await c('classes'),'grades':await c('grades'),'attendance':await c('attendance')}; }
}
