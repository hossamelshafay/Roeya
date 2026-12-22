import 'package:json_annotation/json_annotation.dart';

part 'api_health.g.dart';

/// Exact GET /api/health contract. This is not a model readiness check.
@JsonSerializable(createToJson: false, checked: true)
class ApiHealth {
  const ApiHealth({required this.status});

  final String status;

  bool get isHealthy => status == 'ok';

  factory ApiHealth.fromJson(Map<String, dynamic> json) =>
      _$ApiHealthFromJson(json);
}
