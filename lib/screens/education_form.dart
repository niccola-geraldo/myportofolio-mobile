import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/models/education.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:myportofolio_mobile/widgets/auth_guard.dart';
import 'package:myportofolio_mobile/widgets/left_drawer.dart';
import 'package:provider/provider.dart';

Future<bool> openEducationForm(BuildContext context) async {
  if (!await ensureLoggedIn(context) || !context.mounted) return false;

  final created = await Navigator.of(context)
      .push<bool>(MaterialPageRoute(builder: (_) => const EducationFormPage()));
  return created == true;
}

class EducationFormPage extends StatefulWidget {
  const EducationFormPage({super.key});

  @override
  State<EducationFormPage> createState() => _EducationFormPageState();
}

class _EducationFormPageState extends State<EducationFormPage> {
  static const _degrees = {
    'sd': 'SD',
    'smp': 'SMP',
    'sma': 'SMA',
    'sarjana': 'Sarjana (S1)',
    'magister': 'Magister (S2)',
  };
  static const _firstYear = 1900;
  static const _lastYear = 2100;

  static final _htmlTags = RegExp(
    r"""<!--[\s\S]*?-->|</?[a-zA-Z][\w:-]*(?:[^<>"']|"[^"]*"|'[^']*')*>""",
  );
  static final _wholeNumber = RegExp(r'^[0-9]+$');
  static final _decimal = RegExp(
    r'^(?:[0-9]+(?:[.,][0-9]{1,2})?|[.,][0-9]{1,2})$',
  );

  final _formKey = GlobalKey<FormState>();
  final _institution = TextEditingController();
  final _major = TextEditingController();
  final _description = TextEditingController();
  final _startYear = TextEditingController();
  final _endYear = TextEditingController();
  final _gpa = TextEditingController();
  String _degree = 'sarjana';
  bool _isSubmitting = false;

  @override
  void dispose() {
    _institution.dispose();
    _major.dispose();
    _description.dispose();
    _startYear.dispose();
    _endYear.dispose();
    _gpa.dispose();
    super.dispose();
  }

  String _cleanText(String? value) =>
      (value ?? '').replaceAll(_htmlTags, '').trim();

  String? _validateText(String? value, String label, {int? maxLength}) {
    final text = _cleanText(value);
    if (text.isEmpty) return '$label wajib diisi.';
    if (maxLength != null && text.runes.length > maxLength) {
      return '$label maksimal $maxLength karakter.';
    }
    return null;
  }

  int? _parseYear(String value) =>
      _wholeNumber.hasMatch(value) ? int.tryParse(value) : null;

  String? _validateYear(String? value, {bool optional = false}) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return optional ? null : 'Tahun mulai wajib diisi.';

    final year = _parseYear(text);
    if (year == null || year < _firstYear || year > _lastYear) {
      return 'Masukkan tahun antara $_firstYear dan $_lastYear.';
    }
    if (optional) {
      final start = _parseYear(_startYear.text.trim());
      if (start != null && year < start) {
        return 'Tahun selesai harus sama dengan atau setelah tahun mulai.';
      }
    }
    return null;
  }

  String? _validateGpa(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;

    final number = double.tryParse(text.replaceAll(',', '.'));
    if (number == null ||
        !_decimal.hasMatch(text) ||
        number < 0 ||
        number > 4) {
      return 'Masukkan GPA 0–4 dengan maksimal dua angka desimal.';
    }
    return null;
  }

  Future<void> _submit() async {
    if (_isSubmitting || !_formKey.currentState!.validate()) return;

    final auth = context.read<AuthState>();
    final api = context.read<ApiClient>();
    FocusScope.of(context).unfocus();
    setState(() => _isSubmitting = true);

    String? token;

    try {
      if (!await ensureLoggedIn(context) || !mounted) return;
      token = auth.token;
      if (token == null) return;

      final gpa = _gpa.text.trim().replaceAll(',', '.');
      final education = Education(
        institution: _cleanText(_institution.text),
        degree: _degree,
        major: _cleanText(_major.text),
        description: _cleanText(_description.text),
        startYear: int.parse(_startYear.text.trim()),
        endYear: int.tryParse(_endYear.text.trim()),
        gpa: gpa.isEmpty ? null : double.parse(gpa).toStringAsFixed(2),
      );

      await api.createEducation(education, token: token);
      if (!mounted) return;

      _showMessage('Edukasi berhasil ditambahkan.');
      Navigator.of(context).pop(true);
    } on ApiException catch (error) {
      if (!mounted) return;
      if (error.statusCode == 401 && token != null) {
        auth.invalidateToken(token);
      }

      if (error.statusCode == 401) {
        _showMessage('Sesi berakhir. Silakan login kembali.');
        final loggedIn = await ensureLoggedIn(context);
        if (loggedIn && mounted) {
          ScaffoldMessenger.of(context).removeCurrentSnackBar();
        }
        return;
      }

      _showMessage(switch (error.statusCode) {
        400 => 'Server menolak isian edukasi. Periksa kembali formulir.',
        403 => 'Akun ini tidak memiliki izin menambah edukasi.',
        _ => error.message,
      });
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  InputDecoration _decoration(String label, {String? helperText}) {
    return InputDecoration(
      labelText: label,
      helperText: helperText,
      errorMaxLines: 3,
      border: const OutlineInputBorder(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return PopScope(
      canPop: !_isSubmitting,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Tambah Edukasi'),
          backgroundColor: colors.primary,
          foregroundColor: colors.onPrimary,
        ),
        drawer: _isSubmitting
            ? null
            : const LeftDrawer(showEducationForm: false),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        controller: _institution,
                        enabled: !_isSubmitting,
                        decoration: _decoration('Institusi'),
                        validator: (value) =>
                            _validateText(value, 'Institusi', maxLength: 255),
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                        initialValue: _degree,
                        isExpanded: true,
                        decoration: _decoration('Jenjang'),
                        items: [
                          for (final degree in _degrees.entries)
                            DropdownMenuItem(
                              value: degree.key,
                              child: Text(degree.value),
                            ),
                        ],
                        onChanged: _isSubmitting
                            ? null
                            : (value) {
                                if (value != null) _degree = value;
                              },
                        validator: (value) => _degrees.containsKey(value)
                            ? null
                            : 'Pilih jenjang.',
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _major,
                        enabled: !_isSubmitting,
                        decoration: _decoration('Jurusan'),
                        validator: (value) =>
                            _validateText(value, 'Jurusan', maxLength: 255),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _description,
                        enabled: !_isSubmitting,
                        decoration: _decoration('Deskripsi'),
                        keyboardType: TextInputType.multiline,
                        minLines: 3,
                        maxLines: 5,
                        validator: (value) => _validateText(value, 'Deskripsi'),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _startYear,
                        enabled: !_isSubmitting,
                        decoration: _decoration('Tahun Mulai'),
                        keyboardType: TextInputType.number,
                        validator: _validateYear,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _endYear,
                        enabled: !_isSubmitting,
                        decoration: _decoration(
                          'Tahun Selesai (opsional)',
                          helperText: 'Kosongkan jika masih berlangsung.',
                        ),
                        keyboardType: TextInputType.number,
                        validator: (value) =>
                            _validateYear(value, optional: true),
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _gpa,
                        enabled: !_isSubmitting,
                        decoration: _decoration('GPA (opsional)'),
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        validator: _validateGpa,
                      ),
                      const SizedBox(height: 24),
                      FilledButton(
                        onPressed: _isSubmitting ? null : _submit,
                        child: Text(_isSubmitting ? 'Menyimpan…' : 'Simpan'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
