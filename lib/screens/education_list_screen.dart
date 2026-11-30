import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/models/education.dart';
import 'package:myportofolio_mobile/screens/education_detail_screen.dart';
import 'package:myportofolio_mobile/screens/education_form.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/widgets/left_drawer.dart';
import 'package:provider/provider.dart';

class EducationListScreen extends StatefulWidget {
  const EducationListScreen({super.key});

  @override
  State<EducationListScreen> createState() => _EducationListScreenState();
}

class _EducationListScreenState extends State<EducationListScreen> {
  late Future<List<Education>> _educationFuture;

  @override
  void initState() {
    super.initState();
    _educationFuture = context.read<ApiClient>().getEducation();
  }

  Future<void> _reload() async {
    final request = context.read<ApiClient>().getEducation();
    setState(() {
      _educationFuture = request;
    });

    try {
      await request;
    } on ApiException {
      // FutureBuilder displays the error and retry button.
    }
  }

  Future<void> _addEducation() async {
    final created = await openEducationForm(context);
    if (created && mounted) await _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Daftar Edukasi')),
      drawer: LeftDrawer(showEducationList: false, onEducationCreated: _reload),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addEducation,
        icon: const Icon(Icons.add),
        label: const Text('Tambah Edukasi'),
      ),
      body: FutureBuilder<List<Education>>(
        future: _educationFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text('Daftar edukasi gagal dimuat.'),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: _reload,
                      child: const Text('Coba lagi'),
                    ),
                  ],
                ),
              ),
            );
          }

          final entries = snapshot.data ?? const <Education>[];
          return RefreshIndicator(
            onRefresh: _reload,
            child: ListView.builder(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
              itemCount: entries.isEmpty ? 1 : entries.length,
              itemBuilder: (context, index) {
                if (entries.isEmpty) {
                  return const Padding(
                    padding: EdgeInsets.all(24),
                    child: Center(child: Text('Belum ada edukasi.')),
                  );
                }

                final entry = entries[index];
                final degree = entry.degreeDisplay.isEmpty
                    ? entry.degree
                    : entry.degreeDisplay;

                return Card(
                  child: ListTile(
                    title: Text(entry.institution),
                    subtitle: Text('$degree · ${entry.major}'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () {
                      final id = entry.id;
                      if (id == null) return;

                      Navigator.of(context).push<void>(
                        MaterialPageRoute(
                          builder: (_) => EducationDetailScreen(id: id),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
