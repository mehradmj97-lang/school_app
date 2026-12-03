
import 'package:flutter/material.dart';
import 'offline_db.dart';

class OfflineAdminScreen extends StatefulWidget {
  const OfflineAdminScreen({super.key});

  @override
  State<OfflineAdminScreen> createState() => _OfflineAdminScreenState();
}

class _OfflineAdminScreenState extends State<OfflineAdminScreen> {
  int _tab = 0;

  Future<void> _refresh() async {
    if (mounted) setState(() {});
  }

  void _msg(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // ثبت کلاس
  Future<void> _addClass() async {
    final controller = TextEditingController();
    final ok = await _textDialog('نام کلاس', controller);

    if (ok && controller.text.trim().isNotEmpty) {
      try {
        await OfflineDb.instance.addClass(controller.text.trim());
        await _refresh();
        _msg('کلاس ثبت شد');
      } catch (_) {
        _msg('این کلاس قبلاً ثبت شده است');
      }
    }

    controller.dispose();
  }

  // ویرایش کلاس
  Future<void> _editClass(Map<String, Object?> item) async {
    final controller = TextEditingController(
      text: '${item['name'] ?? ''}',
    );

    final ok = await _textDialog('ویرایش نام کلاس', controller);

    if (ok && controller.text.trim().isNotEmpty) {
      try {
        await OfflineDb.instance.updateClass(
          item['id'] as int,
          controller.text.trim(),
        );
        await _refresh();
        _msg('نام کلاس ویرایش شد');
      } catch (_) {
        _msg('این نام کلاس قبلاً ثبت شده است');
      }
    }

    controller.dispose();
  }

  // ثبت دانش‌آموز
  Future<void> _addStudent() async {
    final name = TextEditingController();
    final code = TextEditingController();

    int? classId;
    final classes = await OfflineDb.instance.classes();

    if (!mounted) {
      name.dispose();
      code.dispose();
      return;
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: const Text('ثبت دانش‌آموز'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: name,
                  decoration: const InputDecoration(
                    labelText: 'نام و نام خانوادگی',
                  ),
                ),
                TextField(
                  controller: code,
                  decoration: const InputDecoration(
                    labelText: 'کد دانش‌آموز',
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<int?>(
                  value: classId,
                  decoration: const InputDecoration(labelText: 'کلاس'),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('بدون کلاس'),
                    ),
                    ...classes.map(
                      (item) => DropdownMenuItem<int?>(
                        value: item['id'] as int,
                        child: Text('${item['name']}'),
                      ),
                    ),
                  ],
                  onChanged: (value) {
                    setDialog(() => classId = value);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('لغو'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('ثبت'),
            ),
          ],
        ),
      ),
    );

    if (ok == true && name.text.trim().isNotEmpty) {
      await OfflineDb.instance.addStudent(
        name.text.trim(),
        code.text.trim(),
        classId,
      );
      await _refresh();
      _msg('دانش‌آموز ثبت شد');
    } else if (ok == true) {
      _msg('نام دانش‌آموز را وارد کنید');
    }

    name.dispose();
    code.dispose();
  }

  // ویرایش دانش‌آموز
  Future<void> _editStudent(Map<String, Object?> student) async {
    final id = student['id'] as int;
    final name = TextEditingController(
      text: '${student['name'] ?? ''}',
    );
    final code = TextEditingController(
      text: '${student['code'] ?? ''}',
    );

    int? classId = student['class_id'] as int?;
    final classes = await OfflineDb.instance.classes();

    if (!mounted) {
      name.dispose();
      code.dispose();
      return;
    }

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          title: const Text('ویرایش دانش‌آموز'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: name,
                  decoration: const InputDecoration(
                    labelText: 'نام و نام خانوادگی',
                  ),
                ),
                TextField(
                  controller: code,
                  decoration: const InputDecoration(
                    labelText: 'کد دانش‌آموز',
                  ),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<int?>(
                  value: classId,
                  decoration: const InputDecoration(labelText: 'کلاس'),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('بدون کلاس'),
                    ),
                    ...classes.map(
                      (item) => DropdownMenuItem<int?>(
                        value: item['id'] as int,
                        child: Text('${item['name']}'),
                      ),
                    ),
                  ],
                  onChanged: (value) {
                    setDialog(() => classId = value);
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('لغو'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('ذخیره تغییرات'),
            ),
          ],
        ),
      ),
    );

    if (ok == true) {
      if (name.text.trim().isEmpty) {
        _msg('نام دانش‌آموز نمی‌تواند خالی باشد');
      } else {
        await OfflineDb.instance.updateStudent(
          id,
          name.text.trim(),
          code.text.trim(),
          classId,
        );
        await _refresh();
        _msg('اطلاعات دانش‌آموز ویرایش شد');
      }
    }

    name.dispose();
    code.dispose();
  }

  // ثبت نمره
  Future<void> _addGrade() async {
    final students = await OfflineDb.instance.students();

    if (students.isEmpty) {
      _msg('ابتدا دانش‌آموز ثبت کنید');
      return;
    }

    int? studentId = students.first['id'] as int;
    final subject = TextEditingController();
    final score = TextEditingController();
    final term = TextEditingController(text: 'نوبت اول');

    if (!mounted) return;

    final result = await _gradeDialog(
      students,
      studentId,
      subject,
      score,
      term,
      'ثبت نمره',
    );
    final ok = result != null;
    studentId = result;

    final value = double.tryParse(score.text);

    if (ok == true &&
        studentId != null &&
        subject.text.trim().isNotEmpty &&
        value != null &&
        value >= 0 &&
        value <= 20) {
      await OfflineDb.instance.addGrade(
        studentId,
        subject.text.trim(),
        value,
        term.text.trim(),
      );
      await _refresh();
      _msg('نمره ثبت شد');
    } else if (ok == true) {
      _msg('اطلاعات نمره معتبر نیست');
    }

    subject.dispose();
    score.dispose();
    term.dispose();
  }

  // ویرایش نمره
  Future<void> _editGrade(Map<String, Object?> grade) async {
    final students = await OfflineDb.instance.students();

    if (students.isEmpty) {
      _msg('دانش‌آموزی وجود ندارد');
      return;
    }

    int? studentId = grade['student_id'] as int;
    final subject = TextEditingController(
      text: '${grade['subject'] ?? ''}',
    );
    final score = TextEditingController(
      text: '${grade['score'] ?? ''}',
    );
    final term = TextEditingController(
      text: '${grade['term'] ?? ''}',
    );

    if (!mounted) {
      subject.dispose();
      score.dispose();
      term.dispose();
      return;
    }

    final result = await _gradeDialog(
      students,
      studentId,
      subject,
      score,
      term,
      'ویرایش نمره',
    );
    final ok = result != null;
    studentId = result;

    final value = double.tryParse(score.text);

    if (ok == true &&
        studentId != null &&
        subject.text.trim().isNotEmpty &&
        value != null &&
        value >= 0 &&
        value <= 20) {
      await OfflineDb.instance.updateGrade(
        grade['id'] as int,
        studentId,
        subject.text.trim(),
        value,
        term.text.trim(),
      );
      await _refresh();
      _msg('نمره ویرایش شد');
    } else if (ok == true) {
      _msg('اطلاعات نمره معتبر نیست');
    }

    subject.dispose();
    score.dispose();
    term.dispose();
  }

  Future<int?> _gradeDialog(
    List<Map<String, Object?>> students,
    int? initialStudentId,
    TextEditingController subject,
    TextEditingController score,
    TextEditingController term,
    String title,
  ) async {
    int? studentId = initialStudentId;

    return await showDialog<int?>(
          context: context,
          builder: (ctx) => StatefulBuilder(
            builder: (ctx, setDialog) => AlertDialog(
              title: Text(title),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<int>(
                      value: studentId,
                      decoration: const InputDecoration(
                        labelText: 'دانش‌آموز',
                      ),
                      items: students.map((s) {
                        return DropdownMenuItem<int>(
                          value: s['id'] as int,
                          child: Text('${s['name']}'),
                        );
                      }).toList(),
                      onChanged: (v) {
                        setDialog(() => studentId = v);
                      },
                    ),
                    TextField(
                      controller: subject,
                      decoration: const InputDecoration(labelText: 'درس'),
                    ),
                    TextField(
                      controller: score,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      decoration: const InputDecoration(
                        labelText: 'نمره (۰ تا ۲۰)',
                      ),
                    ),
                    TextField(
                      controller: term,
                      decoration: const InputDecoration(labelText: 'نوبت'),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, null),
                  child: const Text('لغو'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, studentId),
                  child: const Text('ذخیره'),
                ),
              ],
            ),
          ),
        );
  }

  // ثبت حضور و غیاب
  Future<void> _addAttendance() async {
    final students = await OfflineDb.instance.students();

    if (students.isEmpty) {
      _msg('ابتدا دانش‌آموز ثبت کنید');
      return;
    }

    int? studentId = students.first['id'] as int;
    String status = 'حاضر';
    final note = TextEditingController();

    if (!mounted) {
      note.dispose();
      return;
    }

    final result = await _attendanceDialog(
      students,
      studentId,
      status,
      note,
      'ثبت حضور و غیاب',
    );

    if (result != null) {
      await OfflineDb.instance.addAttendance(
        result['studentId'] as int,
        result['status'] as String,
        note.text.trim(),
      );
      await _refresh();
      _msg('حضور و غیاب ثبت شد');
    }

    note.dispose();
  }

  // ویرایش حضور و غیاب
  Future<void> _editAttendance(Map<String, Object?> item) async {
    final students = await OfflineDb.instance.students();

    if (students.isEmpty) {
      _msg('دانش‌آموزی وجود ندارد');
      return;
    }

    int? studentId = item['student_id'] as int;
    String status = '${item['status']}';
    final note = TextEditingController(
      text: '${item['note'] ?? ''}',
    );

    if (!mounted) {
      note.dispose();
      return;
    }

    final result = await _attendanceDialog(
      students,
      studentId,
      status,
      note,
      'ویرایش حضور و غیاب',
    );

    if (result != null) {
      await OfflineDb.instance.updateAttendance(
        item['id'] as int,
        result['studentId'] as int,
        result['status'] as String,
        note.text.trim(),
      );
      await _refresh();
      _msg('حضور و غیاب ویرایش شد');
    }

    note.dispose();
  }

  Future<Map<String, Object?>?> _attendanceDialog(
    List<Map<String, Object?>> students,
    int? initialStudentId,
    String initialStatus,
    TextEditingController note,
    String title,
  ) async {
    int? studentId = initialStudentId;
    String status = initialStatus;

    return await showDialog<Map<String, Object?>?>(
          context: context,
          builder: (ctx) => StatefulBuilder(
            builder: (ctx, setDialog) => AlertDialog(
              title: Text(title),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<int>(
                      value: studentId,
                      decoration: const InputDecoration(
                        labelText: 'دانش‌آموز',
                      ),
                      items: students.map((s) {
                        return DropdownMenuItem<int>(
                          value: s['id'] as int,
                          child: Text('${s['name']}'),
                        );
                      }).toList(),
                      onChanged: (v) {
                        setDialog(() => studentId = v);
                      },
                    ),
                    DropdownButtonFormField<String>(
                      value: status,
                      decoration: const InputDecoration(
                        labelText: 'وضعیت',
                      ),
                      items: ['حاضر', 'غایب', 'تأخیر', 'موجه'].map((s) {
                        return DropdownMenuItem<String>(
                          value: s,
                          child: Text(s),
                        );
                      }).toList(),
                      onChanged: (v) {
                        setDialog(() => status = v ?? status);
                      },
                    ),
                    TextField(
                      controller: note,
                      decoration: const InputDecoration(
                        labelText: 'توضیحات',
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx, null),
                  child: const Text('لغو'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(ctx, {'studentId': studentId, 'status': status}),
                  child: const Text('ذخیره'),
                ),
              ],
            ),
          ),
        );
  }

  // پنجره ورود متن
  Future<bool> _textDialog(
    String title,
    TextEditingController controller,
  ) async {
    return await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(title),
            content: TextField(controller: controller),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('لغو'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('ثبت'),
              ),
            ],
          ),
        ) ??
        false;
  }

  // نمایش فهرست
  Widget _list(
    List<Map<String, Object?>> rows,
    String empty,
    Widget Function(Map<String, Object?>) itemBuilder,
  ) {
    if (rows.isEmpty) {
      return Center(child: Text(empty));
    }

    return ListView.builder(
      itemCount: rows.length,
      itemBuilder: (context, index) {
        return Card(child: itemBuilder(rows[index]));
      },
    );
  }

  // صفحه اصلی
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('مدیریت آفلاین مدرسه'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: FutureBuilder<Map<String, int>>(
        future: OfflineDb.instance.counts(),
        builder: (context, snapshot) {
          final counts = snapshot.data ?? <String, int>{};

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _stat('دانش‌آموز', counts['students'] ?? 0),
                    _stat('کلاس', counts['classes'] ?? 0),
                    _stat('نمره', counts['grades'] ?? 0),
                    _stat('ثبت حضور', counts['attendance'] ?? 0),
                  ],
                ),
              ),
              Expanded(
                child: FutureBuilder<List<Map<String, Object?>>>(
                  future: _data(),
                  builder: (context, dataSnapshot) {
                    if (!dataSnapshot.hasData) {
                      return const Center(
                        child: CircularProgressIndicator(),
                      );
                    }

                    final rows = dataSnapshot.data!;

                    switch (_tab) {
                      case 0:
                        return _list(
                          rows,
                          'هنوز دانش‌آموزی ثبت نشده',
                          (r) => ListTile(
                            title: Text('${r['name']}'),
                            subtitle: Text(
                              'کد: ${r['code'] ?? '—'} | کلاس: ${r['class_name'] ?? '—'}',
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(
                                    Icons.edit,
                                    color: Colors.blue,
                                  ),
                                  tooltip: 'ویرایش',
                                  onPressed: () => _editStudent(r),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Colors.red,
                                  ),
                                  tooltip: 'حذف',
                                  onPressed: () => _confirmDelete(
                                    'students',
                                    r['id'] as int,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );

                      case 1:
                        return _list(
                          rows,
                          'هنوز کلاسی ثبت نشده',
                          (r) => ListTile(
                            title: Text('${r['name']}'),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(
                                    Icons.edit,
                                    color: Colors.blue,
                                  ),
                                  tooltip: 'ویرایش کلاس',
                                  onPressed: () => _editClass(r),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Colors.red,
                                  ),
                                  onPressed: () => _confirmDelete(
                                    'classes',
                                    r['id'] as int,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );

                      case 2:
                        return _list(
                          rows,
                          'هنوز نمره‌ای ثبت نشده',
                          (r) => ListTile(
                            title: Text(
                              '${r['student_name']} — ${r['subject']}',
                            ),
                            subtitle: Text(
                              'نمره: ${r['score']} | ${r['term'] ?? ''}',
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(
                                    Icons.edit,
                                    color: Colors.blue,
                                  ),
                                  tooltip: 'ویرایش نمره',
                                  onPressed: () => _editGrade(r),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Colors.red,
                                  ),
                                  onPressed: () => _confirmDelete(
                                    'grades',
                                    r['id'] as int,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );

                      default:
                        return _list(
                          rows,
                          'هنوز حضور و غیابی ثبت نشده',
                          (r) => ListTile(
                            title: Text(
                              '${r['student_name']} — ${r['status']}',
                            ),
                            subtitle: Text(
                              '${r['date']} ${r['note'] ?? ''}',
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: const Icon(
                                    Icons.edit,
                                    color: Colors.blue,
                                  ),
                                  tooltip: 'ویرایش حضور و غیاب',
                                  onPressed: () => _editAttendance(r),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Colors.red,
                                  ),
                                  onPressed: () => _confirmDelete(
                                    'attendance',
                                    r['id'] as int,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                    }
                  },
                ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (index) {
          setState(() => _tab = index);
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.people_outline),
            label: 'دانش‌آموز',
          ),
          NavigationDestination(
            icon: Icon(Icons.class_outlined),
            label: 'کلاس',
          ),
          NavigationDestination(
            icon: Icon(Icons.grade_outlined),
            label: 'نمرات',
          ),
          NavigationDestination(
            icon: Icon(Icons.fact_check_outlined),
            label: 'حضور',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          if (_tab == 0) {
            _addStudent();
          } else if (_tab == 1) {
            _addClass();
          } else if (_tab == 2) {
            _addGrade();
          } else {
            _addAttendance();
          }
        },
        icon: const Icon(Icons.add),
        label: Text(
          _tab == 0
              ? 'دانش‌آموز جدید'
              : _tab == 1
                  ? 'کلاس جدید'
                  : _tab == 2
                      ? 'ثبت نمره'
                      : 'ثبت حضور',
        ),
      ),
    );
  }

  Future<List<Map<String, Object?>>> _data() {
    if (_tab == 0) return OfflineDb.instance.students();
    if (_tab == 1) return OfflineDb.instance.classes();
    if (_tab == 2) return OfflineDb.instance.grades();
    return OfflineDb.instance.attendance();
  }

  Widget _stat(String label, int number) {
    return Container(
      width: MediaQuery.of(context).size.width / 2 - 20,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.secondaryContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Text(
            '$number',
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(label),
        ],
      ),
    );
  }

  // حذف اطلاعات
  Future<void> _confirmDelete(String table, int id) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('حذف مورد'),
        content: const Text('از حذف مطمئن هستید؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('نه'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await OfflineDb.instance.delete(table, id);
        await _refresh();
        _msg('مورد با موفقیت حذف شد');
      } catch (_) {
        _msg('حذف امکان‌پذیر نیست؛ ممکن است اطلاعات وابسته داشته باشد');
      }
    }
  }
}
