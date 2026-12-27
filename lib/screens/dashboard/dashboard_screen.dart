import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/constants/app_colors.dart';
import '../../core/constants/app_constants.dart';
import '../../core/utils/formatters.dart';
import '../../providers/auth_provider.dart';
import '../../providers/estimate_provider.dart';
import '../../widgets/empty_state.dart';
import '../../widgets/metric_card.dart';
import '../../widgets/status_badge.dart';
import '../clients/client_list_screen.dart';
import '../estimates/estimate_detail_screen.dart';
import '../estimates/estimate_form_screen.dart';
import '../profile/profile_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    final estimateProvider = context.read<EstimateProvider>();
    await Future.wait([
      estimateProvider.fetchDashboardStats(),
      estimateProvider.fetchEstimates(),
    ]);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final estimateProvider = context.watch<EstimateProvider>();
    final user = authProvider.currentUser;
    final currency = user?.currency ?? 'INR';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              user?.companyName.isNotEmpty == true
                  ? user!.companyName
                  : 'SMIB Estimates',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const Text(
              'Business Estimates Dashboard',
              style: TextStyle(
                fontSize: 12,
                color: AppColors.textMuted,
                fontWeight: FontWeight.normal,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon:
                const Icon(Icons.people_outline, color: AppColors.textPrimary),
            tooltip: 'Clients',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ClientListScreen()),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.account_circle_outlined,
                color: AppColors.textPrimary),
            tooltip: 'Profile',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProfileScreen()),
              );
            },
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        color: AppColors.primary,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // Stats Grid
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    GridView.count(
                      crossAxisCount: 2,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 8,
                      childAspectRatio: 2.0,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        MetricCard(
                          title: 'Accepted Revenue',
                          value: Formatters.formatCurrency(
                              estimateProvider.stats.totalRevenue,
                              currency: currency),
                          icon: Icons.check_circle_outline,
                          iconColor: AppColors.statusAccepted,
                          iconBgColor: AppColors.statusAcceptedBg,
                        ),
                        MetricCard(
                          title: 'Pending Revenue',
                          value: Formatters.formatCurrency(
                              estimateProvider.stats.pendingRevenue,
                              currency: currency),
                          icon: Icons.schedule_outlined,
                          iconColor: AppColors.statusSent,
                          iconBgColor: AppColors.statusSentBg,
                        ),
                        MetricCard(
                          title: 'Total Estimates',
                          value: '${estimateProvider.stats.totalEstimates}',
                          icon: Icons.receipt_long_outlined,
                          iconColor: AppColors.primary,
                          iconBgColor: AppColors.primarySubtle,
                        ),
                        MetricCard(
                          title: 'Draft Estimates',
                          value: '${estimateProvider.stats.draftEstimates}',
                          icon: Icons.edit_note_outlined,
                          iconColor: AppColors.statusDraft,
                          iconBgColor: AppColors.statusDraftBg,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Search Field
                    TextField(
                      controller: _searchController,
                      onChanged: (val) => estimateProvider.setSearch(val),
                      decoration: InputDecoration(
                        hintText: 'Search by client or estimate #...',
                        prefixIcon: const Icon(Icons.search,
                            size: 20, color: AppColors.textMuted),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, size: 18),
                                onPressed: () {
                                  _searchController.clear();
                                  estimateProvider.setSearch('');
                                },
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Status Filters
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: ['All', ...AppConstants.estimateStatuses]
                            .map((status) {
                          final isSelected =
                              estimateProvider.selectedStatusFilter == status;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: FilterChip(
                              selected: isSelected,
                              label: Text(status),
                              selectedColor: AppColors.primary,
                              labelStyle: TextStyle(
                                color: isSelected
                                    ? Colors.white
                                    : AppColors.textSecondary,
                                fontSize: 13,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.w500,
                              ),
                              backgroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                                side: BorderSide(
                                  color: isSelected
                                      ? AppColors.primary
                                      : AppColors.divider,
                                ),
                              ),
                              showCheckmark: false,
                              onSelected: (_) =>
                                  estimateProvider.setFilter(status),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Estimates List or Empty
            if (estimateProvider.isLoading &&
                estimateProvider.estimates.isEmpty)
              const SliverFillRemaining(
                child: Center(
                    child: CircularProgressIndicator(color: AppColors.primary)),
              )
            else if (estimateProvider.estimates.isEmpty)
              SliverFillRemaining(
                child: EmptyState(
                  icon: Icons.receipt_long_outlined,
                  title: 'No Estimates Found',
                  message: estimateProvider.searchQuery.isNotEmpty
                      ? 'No estimates matched your search criteria.'
                      : 'You haven\'t created any estimates yet. Tap the button below to create your first professional estimate.',
                ),
              )
            else
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 80),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final est = estimateProvider.estimates[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    EstimateDetailScreen(estimateId: est.id),
                              ),
                            );
                          },
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      est.estimateNumber,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.primary,
                                      ),
                                    ),
                                    StatusBadge(status: est.status),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  est.client?.name ?? 'Client',
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(Icons.calendar_today_outlined,
                                        size: 14, color: AppColors.textMuted),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Date: ${Formatters.formatDate(est.estimateDate)}',
                                      style: const TextStyle(
                                          fontSize: 12,
                                          color: AppColors.textSecondary),
                                    ),
                                    if (est.expiryDate != null &&
                                        est.expiryDate!.isNotEmpty) ...[
                                      const SizedBox(width: 12),
                                      const Icon(Icons.event_busy_outlined,
                                          size: 14, color: AppColors.textMuted),
                                      const SizedBox(width: 4),
                                      Text(
                                        'Expires: ${Formatters.formatDate(est.expiryDate)}',
                                        style: const TextStyle(
                                            fontSize: 12,
                                            color: AppColors.textSecondary),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 12),
                                const Divider(),
                                const SizedBox(height: 8),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      '${est.items.length} ${est.items.length == 1 ? 'item' : 'items'}',
                                      style: const TextStyle(
                                          fontSize: 13,
                                          color: AppColors.textMuted),
                                    ),
                                    Text(
                                      Formatters.formatCurrency(est.totalAmount,
                                          currency: est.currency),
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.textPrimary,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                    childCount: estimateProvider.estimates.length,
                  ),
                ),
              ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const EstimateFormScreen()),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('New Estimate',
            style: TextStyle(fontWeight: FontWeight.w600)),
      ),
    );
  }
}
