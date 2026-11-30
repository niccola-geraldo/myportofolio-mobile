import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:myportofolio_mobile/main.dart';
import 'package:myportofolio_mobile/screens/education_form.dart';
import 'package:myportofolio_mobile/screens/menu.dart';
import 'package:myportofolio_mobile/services/api_client.dart';

const _educationEndpoint = '/api/v1/education/';
const _educationId = '4985eae6-a23d-4aa3-8596-fdcc9dfcfa97';
const _educationDetailEndpoint = '$_educationEndpoint$_educationId/';
const _educationPayload = {
  'institution': 'Universitas Indonesia',
  'degree': 'magister',
  'major': 'Ilmu Komputer',
  'description': 'Belajar pengembangan aplikasi.',
  'start_year': 2024,
  'end_year': null,
  'gpa': '3.75',
};
const _education = {
  ..._educationPayload,
  'id': _educationId,
  'degree_display': 'Magister (S2)',
  'is_ongoing': true,
  'star_count': 0,
  'is_starred': false,
};

Future<void> _startApp(
  WidgetTester tester,
  Future<http.Response> Function(http.Request) onRequest,
) async {
  final api = ApiClient(client: MockClient(onRequest));
  addTearDown(api.close);
  await tester.pumpWidget(MyApp(apiClient: api));
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _selectDrawerItem(WidgetTester tester, String label) async {
  await _tap(tester, find.byIcon(Icons.menu));
  await _tap(
    tester,
    find.descendant(of: find.byType(Drawer), matching: find.text(label)),
  );
}

Future<void> _fillField(WidgetTester tester, String label, String text) async {
  final field = find.widgetWithText(TextFormField, label);
  await tester.ensureVisible(field);
  await tester.enterText(field, text);
  await tester.pumpAndSettle();
}

Future<void> _login(WidgetTester tester) async {
  await _fillField(tester, 'Username', 'owner');
  await _fillField(tester, 'Password', 'secret');
  await _tap(tester, find.widgetWithText(FilledButton, 'Login'));
}

Future<void> _expectLoginAndCancel(WidgetTester tester) async {
  expect(find.widgetWithText(AppBar, 'Login'), findsOneWidget);
  expect(find.byType(EducationFormPage), findsNothing);
  await tester.binding.handlePopRoute();
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Kartu membuka daftar dan detail edukasi tanpa login', (
    tester,
  ) async {
    final paths = <String>[];
    await _startApp(tester, (request) async {
      expect(request.method, 'GET');
      expect(request.headers['authorization'], isNull);
      paths.add(request.url.path);
      return switch (request.url.path) {
        _educationEndpoint => http.Response(jsonEncode([_education]), 200),
        _educationDetailEndpoint => http.Response(jsonEncode(_education), 200),
        _ => fail('Permintaan tidak terduga: ${request.url}'),
      };
    });

    await _tap(tester, find.text('Lihat Edukasi'));
    expect(find.widgetWithText(AppBar, 'Daftar Edukasi'), findsOneWidget);
    await _tap(tester, find.text('Universitas Indonesia'));
    expect(find.widgetWithText(AppBar, 'Detail Edukasi'), findsOneWidget);
    expect(
      find.byWidgetPredicate(
        (widget) =>
            widget is SelectableText &&
            widget.data == 'Belajar pengembangan aplikasi.',
      ),
      findsOneWidget,
    );
    expect(paths, [_educationEndpoint, _educationDetailEndpoint]);
  });

  testWidgets('Daftar edukasi dapat dicoba ulang dan disegarkan', (
    tester,
  ) async {
    var requests = 0;
    await _startApp(tester, (request) async {
      expect(request.url.path, _educationEndpoint);
      expect(request.method, 'GET');
      requests++;
      return switch (requests) {
        1 => http.Response('{}', 503),
        2 => http.Response('[]', 200),
        _ => http.Response(jsonEncode([_education]), 200),
      };
    });

    await _tap(tester, find.text('Lihat Edukasi'));
    expect(find.text('Daftar edukasi gagal dimuat.'), findsOneWidget);
    await _tap(tester, find.text('Coba lagi'));
    expect(find.text('Belum ada edukasi.'), findsOneWidget);
    await tester.drag(find.byType(RefreshIndicator), const Offset(0, 320));
    await tester.pumpAndSettle();
    expect(find.text('Universitas Indonesia'), findsOneWidget);
    expect(requests, 3);
  });

  testWidgets('Kartu, drawer, dan tombol daftar meminta login', (tester) async {
    await _startApp(tester, (request) async {
      expect(request.url.path, _educationEndpoint);
      expect(request.method, 'GET');
      return http.Response('[]', 200);
    });
    final home = tester.element(find.byType(MyHomePage));

    await _tap(tester, find.text('Tambah Edukasi'));
    await _expectLoginAndCancel(tester);
    expect(tester.element(find.byType(MyHomePage)), same(home));

    await _selectDrawerItem(tester, 'Add Education');
    await _expectLoginAndCancel(tester);
    expect(tester.element(find.byType(MyHomePage)), same(home));

    await _selectDrawerItem(tester, 'Lihat Edukasi');
    expect(find.widgetWithText(AppBar, 'Daftar Edukasi'), findsOneWidget);
    await _tap(tester, find.text('Tambah Edukasi'));
    await _expectLoginAndCancel(tester);
    expect(find.widgetWithText(AppBar, 'Daftar Edukasi'), findsOneWidget);
  });

  testWidgets(
    'Simpan memvalidasi isian dan memuat ulang daftar setelah login ulang',
    (tester) async {
      var loginRequests = 0;
      var listRequests = 0;
      var createRequests = 0;
      var saved = false;
      await _startApp(tester, (request) async {
        switch (request.url.path) {
          case '/api/v1/auth/token/':
            expect(request.method, 'POST');
            expect(jsonDecode(request.body), {
              'username': 'owner',
              'password': 'secret',
            });
            loginRequests++;
            return http.Response(
              jsonEncode({'token': 'test-token-$loginRequests'}),
              200,
            );
          case _educationEndpoint:
            if (request.method == 'GET') {
              listRequests++;
              expect(request.headers['authorization'], isNull);
              return http.Response(jsonEncode(saved ? [_education] : []), 200);
            }
            createRequests++;
            expect(request.method, 'POST');
            expect(
              request.headers['authorization'],
              'Token test-token-$createRequests',
            );
            expect(jsonDecode(request.body), _educationPayload);
            if (createRequests == 1) return http.Response('{}', 401);
            saved = true;
            return http.Response(jsonEncode(_education), 201);
          default:
            fail('Permintaan tidak terduga: ${request.url}');
        }
      });

      await _tap(tester, find.text('Lihat Edukasi'));
      expect(find.text('Belum ada edukasi.'), findsOneWidget);
      await _tap(tester, find.text('Tambah Edukasi'));
      await _login(tester);

      final save = find.widgetWithText(FilledButton, 'Simpan');
      await _fillField(tester, 'Institusi', '   ');
      await _fillField(tester, 'Jurusan', 'Ilmu Komputer');
      await _fillField(tester, 'Deskripsi', 'Belajar pengembangan aplikasi.');
      await _fillField(tester, 'Tahun Mulai', '2024');
      await _fillField(tester, 'Tahun Selesai (opsional)', '2023');
      await _fillField(tester, 'GPA (opsional)', '4.01');
      await _tap(tester, save);
      expect(find.text('Institusi wajib diisi.'), findsOneWidget);
      expect(
        find.text('Tahun selesai harus sama dengan atau setelah tahun mulai.'),
        findsOneWidget,
      );
      expect(
        find.text('Masukkan GPA 0–4 dengan maksimal dua angka desimal.'),
        findsOneWidget,
      );
      expect(createRequests, 0);

      await _fillField(tester, 'Institusi', '<b>Universitas Indonesia</b>');
      await _tap(tester, find.byType(DropdownButtonFormField<String>));
      await _tap(tester, find.text('Magister (S2)').last);
      await _fillField(tester, 'Tahun Selesai (opsional)', '');
      await _fillField(tester, 'GPA (opsional)', '3,75');
      await _tap(tester, save);
      expect(find.widgetWithText(AppBar, 'Login'), findsOneWidget);
      await _login(tester);
      expect(find.byType(EducationFormPage), findsOneWidget);
      expect(find.text('Ilmu Komputer'), findsOneWidget);
      expect(createRequests, 1);

      await _tap(tester, save);
      expect(find.widgetWithText(AppBar, 'Daftar Edukasi'), findsOneWidget);
      expect(find.text('Universitas Indonesia'), findsOneWidget);
      expect(find.text('Edukasi berhasil ditambahkan.'), findsOneWidget);
      expect(loginRequests, 2);
      expect(createRequests, 2);
      expect(listRequests, 2);
    },
  );

  testWidgets('Simpan tetap terjangkau saat papan ketik tampil', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);

    await _startApp(tester, (request) async {
      expect(request.url.path, '/api/v1/auth/token/');
      return http.Response('{"token":"test-token"}', 200);
    });
    await _selectDrawerItem(tester, 'Add Education');
    await _login(tester);

    await _fillField(tester, 'GPA (opsional)', '3,75');
    expect(tester.testTextInput.isVisible, isTrue);
    tester.view.viewInsets = const FakeViewPadding(bottom: 240);
    await tester.pumpAndSettle();

    final save = find.widgetWithText(FilledButton, 'Simpan');
    await tester.ensureVisible(save);
    expect(save.hitTestable(), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
