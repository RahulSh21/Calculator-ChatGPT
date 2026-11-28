import 'package:calculator/features/converter/domain/unit_catalog.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final unitCatalogProvider = FutureProvider<UnitCatalog>((ref) async {
  final source = await rootBundle.loadString('assets/units/units.json');
  return UnitCatalog.decode(source);
});
