import 'package:flutter_test/flutter_test.dart';
import 'package:hoczita_app/core/services/vietnam_location_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('loads 34 Vietnam provinces from vn-geo local asset without network', () async {
    final provinces = await VietnamLocationService.instance.getProvinces();

    expect(provinces.length, 34);
    expect(
      provinces.any((p) => p['title'].toString().contains('Hồ Chí Minh')),
      isTrue,
    );
    expect(
      provinces.any((p) => p['title'].toString().contains('Hà Nội')),
      isTrue,
    );
  });

  test('loads wards for a valid province by code and name from vn-geo asset', () async {
    final wardsByCode = await VietnamLocationService.instance.getAdministratives(
      provinceId: '01',
    );
    final wardsByName = await VietnamLocationService.instance.getAdministratives(
      provinceId: 'Hà Nội',
    );

    expect(wardsByCode, isNotEmpty);
    expect(wardsByCode.length, wardsByName.length);
    expect(wardsByCode.first['id'].toString().trim(), isNotEmpty);
    expect(wardsByCode.first['title'].toString().contains(','), isFalse);
  });
}
