class DashboardStatsModel {
  final int totalEstimates;
  final int draftEstimates;
  final int sentEstimates;
  final int acceptedEstimates;
  final int rejectedEstimates;
  final double totalRevenue;
  final double pendingRevenue;

  DashboardStatsModel({
    this.totalEstimates = 0,
    this.draftEstimates = 0,
    this.sentEstimates = 0,
    this.acceptedEstimates = 0,
    this.rejectedEstimates = 0,
    this.totalRevenue = 0.0,
    this.pendingRevenue = 0.0,
  });

  factory DashboardStatsModel.fromJson(Map<String, dynamic> json) {
    return DashboardStatsModel(
      totalEstimates: json['total_estimates'] ?? 0,
      draftEstimates: json['draft_estimates'] ?? 0,
      sentEstimates: json['sent_estimates'] ?? 0,
      acceptedEstimates: json['accepted_estimates'] ?? 0,
      rejectedEstimates: json['rejected_estimates'] ?? 0,
      totalRevenue: (json['total_revenue'] is num) ? (json['total_revenue'] as num).toDouble() : 0.0,
      pendingRevenue: (json['pending_revenue'] is num) ? (json['pending_revenue'] as num).toDouble() : 0.0,
    );
  }
}

