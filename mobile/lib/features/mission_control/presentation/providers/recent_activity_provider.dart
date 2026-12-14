import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/providers/core_providers.dart';

class RecentActivityItem {
  final String type;
  final String title;
  final String subtitle;
  final int xp;
  final String timestamp;

  const RecentActivityItem({
    required this.type,
    required this.title,
    required this.subtitle,
    required this.xp,
    required this.timestamp,
  });

  factory RecentActivityItem.fromJson(Map<String, dynamic> json) {
    return RecentActivityItem(
      type: (json['type'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      subtitle: (json['subtitle'] ?? '').toString(),
      xp: (json['xp'] as num?)?.toInt() ?? 0,
      timestamp: (json['timestamp'] ?? '').toString(),
    );
  }
}

final recentActivityProvider =
    FutureProvider.autoDispose<List<RecentActivityItem>>((ref) async {
      final apiClient = ref.watch(apiClientProvider);
      final response = await apiClient.get<Map<String, dynamic>>(
        ApiEndpoints.recentActivity,
      );
      final list = response.data?['activities'] as List<dynamic>? ?? const [];
      return list
          .whereType<Map<String, dynamic>>()
          .map(RecentActivityItem.fromJson)
          .toList();
    });
