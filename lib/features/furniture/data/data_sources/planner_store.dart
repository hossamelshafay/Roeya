import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:roeya/features/furniture/domain/entities/furniture_catalog.dart';

import '../repos/planner_repo.dart';

/// Android app-private preferences, partitioned by authenticated account.
class PlannerStore implements PlannerRepository {
  const PlannerStore(this._preferences, this.owner);
  final SharedPreferences _preferences;
  final String? owner;
  String get _key {
    if (owner == null || owner!.isEmpty) {
      throw StateError('Sign in to persist a planner.');
    }
    return 'roeya.planner.v1.${Uri.encodeComponent(owner!)}';
  }

  @override
  List<FurniturePlannerItem> read() {
    final raw = _preferences.getString(_key);
    if (raw == null) return [];
    final rows = jsonDecode(raw) as List;
    if (rows.length > 200) throw const FormatException('Planner is too large.');
    return rows
        .map((value) {
          final row = value as Map;
          final price = (row['price'] as num).toDouble();
          final quantity = row['quantity'] as int;
          if (!price.isFinite || price < 0 || quantity < 1 || quantity > 999) {
            throw const FormatException('Invalid saved planner.');
          }
          return FurniturePlannerItem(
            id: row['id'] as String,
            title: row['title'] as String,
            price: price,
            estimated: row['estimated'] as bool,
            quantity: quantity,
          );
        })
        .toList(growable: false);
  }

  @override
  Future<void> write(List<FurniturePlannerItem> items) async {
    if (items.length > 200 ||
        items.any(
          (x) =>
              x.quantity > 999 ||
              x.quantity < 1 ||
              !x.price.isFinite ||
              x.price < 0,
        )) {
      throw const FormatException('Planner limit exceeded.');
    }
    final saved = await _preferences.setString(
      _key,
      jsonEncode([
        for (final item in items)
          {
            'id': item.id,
            'title': item.title,
            'price': item.price,
            'estimated': item.estimated,
            'quantity': item.quantity,
          },
      ]),
    );
    if (!saved) throw StateError('Planner storage failed.');
  }
}
