import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/models/education.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:provider/provider.dart';

class EducationDetailScreen extends StatefulWidget {
  const EducationDetailScreen({super.key, required this.id});

  final String id;

  @override
  State<EducationDetailScreen> createState() => _EducationDetailScreenState();
}

class _EducationDetailScreenState extends State<EducationDetailScreen> {
  late Future<Education> _detailFuture;

  @override
  void initState() {
    super.initState();
    _detailFuture = context.read<ApiClient>().getEducationDetail(widget.id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Edukasi')),
      body: FutureBuilder<Education>(
        future: _detailFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Detail edukasi gagal dimuat.'),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => setState(() {
                      _detailFuture = context
                          .read<ApiClient>()
                          .getEducationDetail(widget.id);
                    }),
                    child: const Text('Coba lagi'),
                  ),
                ],
              ),
            );
          }

          final entry = snapshot.data!;
          final fields = <(String, String)>[
            ('Institusi', entry.institution),
            (
              'Jenjang',
              entry.degreeDisplay.isEmpty ? entry.degree : entry.degreeDisplay,
            ),
            ('Kode jenjang', entry.degree),
            ('Jurusan', entry.major),
            ('Deskripsi', entry.description),
            ('Tahun mulai', entry.startYear.toString()),
            ('Tahun selesai', entry.endYear?.toString() ?? 'Belum diisi'),
            ('GPA', entry.gpa ?? 'Belum diisi'),
            ('Status', entry.isOngoing ? 'Masih berlangsung' : 'Selesai'),
            ('Jumlah bintang', entry.starCount.toString()),
            ('Ditandai', entry.isStarred ? 'Ya' : 'Tidak'),
            ('ID', entry.id ?? widget.id),
          ];

          return SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                for (final (label, value) in fields)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        SelectableText(value),
                      ],
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
