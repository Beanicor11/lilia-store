import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/product.dart';
import '../models/product_sale.dart';
import '../services/product_sales_service.dart';
import '../theme/app_colors.dart';
import '../widgets/store_ui.dart';

class SalesScreen extends StatefulWidget {
  const SalesScreen({super.key, required this.recordedByName});

  final String recordedByName;

  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

enum _SalesPeriod { day, week, month }

class _SalesScreenState extends State<SalesScreen> {
  _SalesPeriod _period = _SalesPeriod.day;
  DateTime _anchorDate = DateTime.now();

  DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  DateTime get _weekStart {
    final d = _dateOnly(_anchorDate);
    return d.subtract(Duration(days: d.weekday - 1));
  }

  DateTime get _weekEnd => _weekStart.add(const Duration(days: 6));

  bool _matchesPeriod(DateTime saleDate) {
    final d = _dateOnly(saleDate);
    final anchor = _dateOnly(_anchorDate);
    switch (_period) {
      case _SalesPeriod.day:
        return d == anchor;
      case _SalesPeriod.week:
        return !d.isBefore(_weekStart) && !d.isAfter(_weekEnd);
      case _SalesPeriod.month:
        return d.year == anchor.year && d.month == anchor.month;
    }
  }

  String _periodTitle() {
    switch (_period) {
      case _SalesPeriod.day:
        return _dateOnly(_anchorDate) == _dateOnly(DateTime.now())
            ? "Today's Overall Sales (${formatDateShort(_anchorDate)})"
            : 'Sales on ${formatDateShort(_anchorDate)}';
      case _SalesPeriod.week:
        return 'Weekly Sales (${DateFormat('MMM d').format(_weekStart)} – ${formatDateShort(_weekEnd)})';
      case _SalesPeriod.month:
        return 'Monthly Sales (${DateFormat('MMMM yyyy').format(_anchorDate)})';
    }
  }

  String _pickerLabel() {
    switch (_period) {
      case _SalesPeriod.day:
        return formatDateShort(_anchorDate);
      case _SalesPeriod.week:
        return '${DateFormat('MMM d').format(_weekStart)} – ${DateFormat('MMM d, yyyy').format(_weekEnd)}';
      case _SalesPeriod.month:
        return DateFormat('MMMM yyyy').format(_anchorDate);
    }
  }

  void _stepPeriod(int delta) {
    setState(() {
      switch (_period) {
        case _SalesPeriod.day:
          _anchorDate = _anchorDate.add(Duration(days: delta));
          break;
        case _SalesPeriod.week:
          _anchorDate = _anchorDate.add(Duration(days: delta * 7));
          break;
        case _SalesPeriod.month:
          _anchorDate = DateTime(_anchorDate.year, _anchorDate.month + delta, 1);
          break;
      }
    });
  }

  Future<void> _pickAnchorDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _anchorDate,
      firstDate: DateTime(2024),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null && mounted) {
      setState(() => _anchorDate = picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<List<ProductSale>>(
        stream: ProductSalesService.instance.watchProductSales(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const StoreLoadingView(label: 'Loading sales summary…');
          }
          final allSales = snapshot.data ?? [];
          final filteredSales = allSales
              .where((s) => _matchesPeriod(s.saleDate))
              .toList();

          double sumCategory(String cat) => filteredSales
              .where((s) => s.category == cat)
              .fold<double>(0, (sum, s) => sum + s.totalAmount);

          final ice = sumCategory(StoreCategories.ice);
          final aice = sumCategory(StoreCategories.aiceIceCream);
          final tindahan = sumCategory(StoreCategories.generalTindahan);
          final overall = ice + aice + tindahan;
          final totalUnits = filteredSales.fold<int>(
            0,
            (sum, s) => sum + s.quantity,
          );

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
            children: [
              StoreSurfaceCard(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    SegmentedButton<_SalesPeriod>(
                      segments: const [
                        ButtonSegment(
                          value: _SalesPeriod.day,
                          label: Text('Day'),
                          icon: Icon(Icons.today_rounded, size: 18),
                        ),
                        ButtonSegment(
                          value: _SalesPeriod.week,
                          label: Text('Week'),
                          icon: Icon(Icons.date_range_rounded, size: 18),
                        ),
                        ButtonSegment(
                          value: _SalesPeriod.month,
                          label: Text('Month'),
                          icon: Icon(Icons.calendar_month_rounded, size: 18),
                        ),
                      ],
                      selected: {_period},
                      onSelectionChanged: (s) =>
                          setState(() => _period = s.first),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        IconButton(
                          tooltip: 'Previous',
                          onPressed: () => _stepPeriod(-1),
                          icon: const Icon(Icons.chevron_left_rounded),
                        ),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: _pickAnchorDate,
                            icon: const Icon(
                              Icons.calendar_today_rounded,
                              size: 16,
                            ),
                            label: Text(_pickerLabel()),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Next',
                          onPressed: () => _stepPeriod(1),
                          icon: const Icon(Icons.chevron_right_rounded),
                        ),
                        TextButton(
                          onPressed: () =>
                              setState(() => _anchorDate = DateTime.now()),
                          child: const Text('Today'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              StoreSurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            _periodTitle(),
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        StoreStatusPill(
                          label: '$totalUnits pcs sold',
                          foreground: AppColors.info,
                          background: AppColors.infoSoft,
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      formatPeso(overall),
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                        color: AppColors.primary,
                      ),
                    ),
                    const Divider(height: 22),
                    _BreakdownRow(label: StoreCategories.ice, amount: ice),
                    const SizedBox(height: 6),
                    _BreakdownRow(
                      label: StoreCategories.aiceIceCream,
                      amount: aice,
                    ),
                    const SizedBox(height: 6),
                    _BreakdownRow(
                      label: StoreCategories.generalTindahan,
                      amount: tindahan,
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow({required this.label, required this.amount});

  final String label;
  final double amount;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 13.5,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          formatPeso(amount),
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      ],
    );
  }
}
