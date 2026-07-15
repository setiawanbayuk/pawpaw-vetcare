import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/formatters.dart';
import '../../core/glass_widgets.dart';
import '../../core/theme.dart';
import '../inventory/inventory_provider.dart';
import 'dashboard_provider.dart';

class RevenueChartWidget extends StatelessWidget {
  const RevenueChartWidget({super.key});

  static const _revenueColor = Color(0xFF4ADE80);
  static const _profitColor = Color(0xFF2DD4BF);

  @override
  Widget build(BuildContext context) {
    return Selector2<
        DashboardProvider,
        InventoryProvider,
        (
          bool,
          RevenueFilter,
          List<RevenueDataPoint>,
          double,
          double,
          String,
        )>(
      selector: (_, dashboard, inventory) {
        final priceMap = DashboardProvider.purchasePriceMap(inventory.items);
        final chartData = dashboard.chartDataWithProfit(priceMap);
        final periodProfit = dashboard.selectedPeriodProfit(priceMap);
        return (
          dashboard.isLoading,
          dashboard.revenueFilter,
          chartData,
          dashboard.selectedPeriodTotal,
          periodProfit,
          dashboard.selectedPeriodLabel,
        );
      },
      builder: (context, data, _) {
        final (
          isLoading,
          filter,
          chartData,
          periodRevenue,
          periodProfit,
          periodLabel,
        ) = data;

        final maxRevenue = chartData.fold<double>(
          0,
          (max, point) => point.amount > max ? point.amount : max,
        );
        final maxProfit = chartData.fold<double>(
          0,
          (max, point) => point.profit > max ? point.profit : max,
        );
        final maxAmount = maxRevenue > maxProfit ? maxRevenue : maxProfit;
        final chartMaxY = maxAmount <= 0 ? 100000.0 : maxAmount * 1.2;
        final provider = Provider.of<DashboardProvider>(context, listen: false);
        final hasData = maxAmount > 0;

        return GlassCard(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Grafik Pemasukan & Untung',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          periodLabel,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppTheme.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        formatRupiah(periodRevenue),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: _revenueColor,
                        ),
                      ),
                      const Text(
                        'Pemasukan',
                        style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        formatRupiah(periodProfit),
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: _profitColor,
                        ),
                      ),
                      const Text(
                        'Untung bersih',
                        style: TextStyle(fontSize: 11, color: AppTheme.textMuted),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildFilterChips(context, provider, filter),
              const SizedBox(height: 12),
              _buildLegend(),
              const SizedBox(height: 16),
              if (isLoading)
                const SizedBox(
                  height: 220,
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (!hasData)
                SizedBox(
                  height: 220,
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.bar_chart_rounded,
                          size: 48,
                          color: AppTheme.textMuted.withValues(alpha: 0.6),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'Belum ada transaksi pada periode ini',
                          style: TextStyle(color: AppTheme.textSecondary),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Isi harga beli di gudang agar untung terhitung',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppTheme.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                RepaintBoundary(
                  child: SizedBox(
                    height: 240,
                    child: BarChart(
                      BarChartData(
                        maxY: chartMaxY,
                        groupsSpace: 10,
                        gridData: FlGridData(
                          show: true,
                          drawVerticalLine: false,
                          horizontalInterval: chartMaxY / 4,
                          getDrawingHorizontalLine: (value) => FlLine(
                            color: Colors.white.withValues(alpha: 0.08),
                            strokeWidth: 1,
                          ),
                        ),
                        borderData: FlBorderData(show: false),
                        titlesData: FlTitlesData(
                          topTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          rightTitles: const AxisTitles(
                            sideTitles: SideTitles(showTitles: false),
                          ),
                          leftTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 44,
                              interval: chartMaxY / 4,
                              getTitlesWidget: (value, meta) {
                                if (value == meta.max || value == meta.min) {
                                  return const SizedBox.shrink();
                                }
                                return Padding(
                                  padding: const EdgeInsets.only(right: 6),
                                  child: Text(
                                    _formatAxisLabel(value),
                                    style: const TextStyle(
                                      fontSize: 10,
                                      color: AppTheme.textMuted,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              reservedSize: 36,
                              getTitlesWidget: (value, meta) {
                                final index = value.toInt();
                                if (index < 0 || index >= chartData.length) {
                                  return const SizedBox.shrink();
                                }
                                return Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Text(
                                    chartData[index].label,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 10,
                                      color: AppTheme.textSecondary,
                                      height: 1.2,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        barGroups: List.generate(chartData.length, (index) {
                          final point = chartData[index];
                          return BarChartGroupData(
                            x: index,
                            barsSpace: 4,
                            barRods: [
                              BarChartRodData(
                                toY: point.amount,
                                width: 10,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(4),
                                ),
                                color: _revenueColor.withValues(alpha: 0.85),
                              ),
                              BarChartRodData(
                                toY: point.profit,
                                width: 10,
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(4),
                                ),
                                color: _profitColor.withValues(alpha: 0.9),
                              ),
                            ],
                          );
                        }),
                        barTouchData: BarTouchData(
                          enabled: true,
                          touchTooltipData: BarTouchTooltipData(
                            getTooltipColor: (_) => const Color(0xFF1E293B),
                            getTooltipItem: (group, groupIndex, rod, rodIndex) {
                              final point = chartData[group.x.toInt()];
                              final isRevenue = rodIndex == 0;
                              final label = isRevenue ? 'Pemasukan' : 'Untung';
                              final value =
                                  isRevenue ? point.amount : point.profit;
                              final color =
                                  isRevenue ? _revenueColor : _profitColor;

                              return BarTooltipItem(
                                '${point.label.replaceAll('\n', ' ')}\n',
                                const TextStyle(
                                  color: AppTheme.textMuted,
                                  fontSize: 11,
                                ),
                                children: [
                                  TextSpan(
                                    text: '$label: ${formatRupiah(value)}',
                                    style: TextStyle(
                                      color: color,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLegend() {
    return Row(
      children: [
        _legendItem(color: _revenueColor, label: 'Pemasukan'),
        const SizedBox(width: 16),
        _legendItem(color: _profitColor, label: 'Untung bersih'),
      ],
    );
  }

  Widget _legendItem({required Color color, required String label}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: AppTheme.textSecondary),
        ),
      ],
    );
  }

  Widget _buildFilterChips(
    BuildContext context,
    DashboardProvider provider,
    RevenueFilter currentFilter,
  ) {
    const filters = [
      (RevenueFilter.daily, 'Harian'),
      (RevenueFilter.weekly, 'Mingguan'),
      (RevenueFilter.monthly, 'Bulanan'),
      (RevenueFilter.yearly, 'Tahunan'),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: filters.map((filter) {
          final isSelected = currentFilter == filter.$1;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: ChoiceChip(
              label: Text(filter.$2),
              selected: isSelected,
              onSelected: (_) => provider.setRevenueFilter(filter.$1),
              selectedColor: AppTheme.primaryColor.withValues(alpha: 0.35),
              backgroundColor: Colors.white.withValues(alpha: 0.06),
              labelStyle: TextStyle(
                color: isSelected ? Colors.white : AppTheme.textSecondary,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                fontSize: 13,
              ),
              side: BorderSide(
                color: isSelected
                    ? AppTheme.primaryColor
                    : Colors.white.withValues(alpha: 0.12),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  String _formatAxisLabel(double value) {
    if (value >= 1000000) {
      return '${(value / 1000000).toStringAsFixed(1)}jt';
    }
    if (value >= 1000) {
      return '${(value / 1000).toStringAsFixed(0)}rb';
    }
    return value.toStringAsFixed(0);
  }
}
