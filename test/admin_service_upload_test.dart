import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uts_a112415676/admin/services/admin_service.dart';

void main() {
  test(
    'product upload uses gambar_file multipart and admin ID header',
    () async {
      SharedPreferences.setMockInitialValues({
        'isLoggedIn': true,
        'userDbId': 7,
        'userId': 'admin',
        'userHakAkses': 1,
      });

      final client = MockClient((request) async {
        expect(request.method, 'POST');
        expect(
          request.headers.entries.any(
            (entry) =>
                entry.key.toLowerCase() == 'x-admin-id' && entry.value == '7',
          ),
          isTrue,
        );
        expect(request.body, contains('name="gambar_file"'));
        return http.Response(jsonEncode({'status': 'ok'}), 200);
      });

      await http.runWithClient(
        () => AdminService.saveProduk(
          action: 'create',
          payload: const {'kd_brg': 'MOKA-01'},
          image: XFile.fromData(utf8.encode('image-bytes'), name: 'moka.png'),
        ),
        () => client,
      );
    },
  );
}
