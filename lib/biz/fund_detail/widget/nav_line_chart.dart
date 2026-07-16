import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../app/theme/app_text_styles.dart';
import '../../../common/models/fund_models.dart';
import '../../../common/theme/market_colors.dart';
import '../util/fund_detail_util.dart';

/// 图表滑动预览：point 非空表示按下中；null 表示手指离开，恢复最新
typedef ChartScrubCallback = void Function(NavPoint? point);

class NavLineChart extends StatefulWidget {
  const NavLineChart({
    super.key,
    required this.points,
    this.isIntraday = false,
    this.onScrub,
    this.enableTimelineZoom = true,
  });

  final List<NavPoint> points;
  final bool isIntraday;
  final ChartScrubCallback? onScrub;

  /// 底部时间轴缩放 / 平移控件
  final bool enableTimelineZoom;

  @override
  State<NavLineChart> createState() => _NavLineChartState();
}

class _NavLineChartState extends State<NavLineChart> {
  /// 可见窗口 [start, end]，对应点下标（含端点）
  double _start = 0;
  double _end = 1;

  List<NavPoint> get _points => widget.points;

  int get _n => _points.length;

  double get _minWindow {
    if (_n < 2) return 1;
    // 至少看约 8 个点，或全长的 5%
    return (_n * 0.05).clamp(2.0, 30.0);
  }

  @override
  void initState() {
    super.initState();
    _resetWindow();
  }

  @override
  void didUpdateWidget(covariant NavLineChart oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_sameSeries(oldWidget.points, widget.points)) {
      _resetWindow();
    }
  }

  bool _sameSeries(List<NavPoint> a, List<NavPoint> b) {
    if (identical(a, b)) return true;
    if (a.length != b.length) return false;
    if (a.isEmpty) return true;
    return a.first.date == b.first.date &&
        a.last.date == b.last.date &&
        a.first.value == b.first.value &&
        a.last.value == b.last.value;
  }

  void _resetWindow() {
    _start = 0;
    _end = (_n - 1).toDouble().clamp(1, double.infinity);
    if (_n < 2) {
      _end = 1;
    }
  }

  void _clampWindow() {
    if (_n < 2) {
      _start = 0;
      _end = 1;
      return;
    }
    final maxIdx = (_n - 1).toDouble();
    var start = _start.clamp(0.0, maxIdx);
    var end = _end.clamp(0.0, maxIdx);
    if (end - start < _minWindow) {
      final mid = (start + end) / 2;
      start = (mid - _minWindow / 2).clamp(0.0, maxIdx);
      end = (start + _minWindow).clamp(0.0, maxIdx);
      start = (end - _minWindow).clamp(0.0, maxIdx);
    }
    _start = start;
    _end = end;
  }

  void _setRange(double start, double end) {
    setState(() {
      _start = start;
      _end = end;
      _clampWindow();
    });
  }

  void _zoom({required bool zoomIn}) {
    final span = _end - _start;
    final factor = zoomIn ? 0.72 : 1.38;
    final newSpan = (span * factor).clamp(_minWindow, (_n - 1).toDouble());
    final mid = (_start + _end) / 2;
    _setRange(mid - newSpan / 2, mid + newSpan / 2);
  }

  void _pan(double delta) {
    final span = _end - _start;
    _setRange(_start + delta, _start + delta + span);
  }

  @override
  Widget build(BuildContext context) {
    if (_points.length < 2) {
      return const Center(child: Text('暂无足够数据绘制走势'));
    }

    final maxIdx = (_n - 1).toDouble();
    var winStart = _start.clamp(0.0, maxIdx);
    var winEnd = _end.clamp(0.0, maxIdx);
    if (winEnd - winStart < _minWindow) {
      final mid = (winStart + winEnd) / 2;
      winStart = (mid - _minWindow / 2).clamp(0.0, maxIdx);
      winEnd = (winStart + _minWindow).clamp(0.0, maxIdx);
      winStart = (winEnd - _minWindow).clamp(0.0, maxIdx);
    }

    final i0 = winStart.floor().clamp(0, _n - 2);
    final i1 = winEnd.ceil().clamp(i0 + 1, _n - 1);
    final visible = _points.sublist(i0, i1 + 1);

    final values = visible.map((p) => p.value).toList();
    final minY = values.reduce((a, b) => a < b ? a : b);
    final maxY = values.reduce((a, b) => a > b ? a : b);
    final pad = ((maxY - minY) * 0.08).clamp(0.001, 999.0);
    final up = visible.last.value >= visible.first.value;
    final color = MarketColors.of(context).trend(up);

    final spots = <FlSpot>[
      for (var i = i0; i <= i1; i++) FlSpot(i.toDouble(), _points[i].value),
    ];

    final dateFmt = DateFormat(widget.isIntraday ? 'HH:mm' : 'MM-dd');
    final showTimeline = widget.enableTimelineZoom && _n >= 8;

    return Column(
      children: [
        Expanded(
          child: LineChart(
            LineChartData(
              minX: i0.toDouble(),
              maxX: i1.toDouble(),
              minY: minY - pad,
              maxY: maxY + pad,
              clipData: const FlClipData.all(),
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: ((maxY - minY) / 4).clamp(0.001, 100),
                getDrawingHorizontalLine: (v) => FlLine(
                  color: Colors.grey.withValues(alpha: 0.2),
                  strokeWidth: 1,
                ),
              ),
              borderData: FlBorderData(show: false),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 48,
                    getTitlesWidget: (value, meta) {
                      return Text(
                        value.toStringAsFixed(3),
                        style: AppTextStyles.chart(),
                      );
                    },
                  ),
                ),
                bottomTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 22,
                    interval: ((i1 - i0) / 4).clamp(1, 999).toDouble(),
                    getTitlesWidget: (value, meta) {
                      final i = value.round();
                      if (i < i0 || i > i1) return const SizedBox.shrink();
                      final step = ((i1 - i0) / 4).ceil().clamp(1, 999);
                      if (i != i0 && i != i1 && (i - i0) % step != 0) {
                        return const SizedBox.shrink();
                      }
                      return Text(
                        dateFmt.format(_points[i].date),
                        style: AppTextStyles.chart(),
                      );
                    },
                  ),
                ),
              ),
              lineTouchData: LineTouchData(
                handleBuiltInTouches: true,
                touchTooltipData: LineTouchTooltipData(
                  getTooltipItems: (touched) {
                    return touched.map((t) {
                      final i = t.x.round().clamp(0, _n - 1);
                      final p = _points[i];
                      final label = widget.isIntraday
                          ? DateFormat('HH:mm').format(p.date)
                          : DateFormat('yyyy-MM-dd').format(p.date);
                      final chg = p.changePercent == null
                          ? ''
                          : '\n${FundDetailUtil.formatChangePercent(p.changePercent!)}';
                      return LineTooltipItem(
                        '$label\n${p.value.toStringAsFixed(4)}$chg',
                        AppTextStyles.number(fontSize: 12, color: Colors.white),
                      );
                    }).toList();
                  },
                ),
                touchCallback: (event, response) {
                  final scrub = widget.onScrub;
                  if (scrub == null) return;

                  final ended = event is FlPanEndEvent ||
                      event is FlPanCancelEvent ||
                      event is FlPointerExitEvent ||
                      event is FlLongPressEnd ||
                      event is FlTapUpEvent ||
                      event is FlTapCancelEvent;
                  if (ended) {
                    scrub(null);
                    return;
                  }

                  final spotsTouched = response?.lineBarSpots;
                  if (spotsTouched == null || spotsTouched.isEmpty) return;
                  final i = spotsTouched.first.x.round().clamp(0, _n - 1);
                  scrub(_enrichedPoint(_points, i));
                },
              ),
              lineBarsData: [
                LineChartBarData(
                  spots: spots,
                  isCurved: true,
                  curveSmoothness: 0.18,
                  color: color,
                  barWidth: 2.2,
                  isStrokeCapRound: true,
                  dotData: const FlDotData(show: false),
                  belowBarData: BarAreaData(
                    show: true,
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        color.withValues(alpha: 0.28),
                        color.withValues(alpha: 0.02),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (showTimeline) ...[
          const SizedBox(height: 4),
          _TimelineZoomBar(
            start: winStart,
            end: winEnd,
            maxIndex: maxIdx,
            minWindow: _minWindow,
            startLabel: dateFmt.format(_points[i0].date),
            endLabel: dateFmt.format(_points[i1].date),
            onRangeChanged: _setRange,
            onZoomIn: () => _zoom(zoomIn: true),
            onZoomOut: () => _zoom(zoomIn: false),
            onReset: () => setState(_resetWindow),
            onPanLeft: () => _pan(-(winEnd - winStart) * 0.25),
            onPanRight: () => _pan((winEnd - winStart) * 0.25),
          ),
        ],
      ],
    );
  }
}

class _TimelineZoomBar extends StatelessWidget {
  const _TimelineZoomBar({
    required this.start,
    required this.end,
    required this.maxIndex,
    required this.minWindow,
    required this.startLabel,
    required this.endLabel,
    required this.onRangeChanged,
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onReset,
    required this.onPanLeft,
    required this.onPanRight,
  });

  final double start;
  final double end;
  final double maxIndex;
  final double minWindow;
  final String startLabel;
  final String endLabel;
  final void Function(double start, double end) onRangeChanged;
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onReset;
  final VoidCallback onPanLeft;
  final VoidCallback onPanRight;

  @override
  Widget build(BuildContext context) {
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    final primary = Theme.of(context).colorScheme.primary;
    final canZoomIn = (end - start) > minWindow + 0.5;
    final canZoomOut = (end - start) < maxIndex - 0.5;
    final canPanLeft = start > 0.05;
    final canPanRight = end < maxIndex - 0.05;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Row(
            children: [
              Text(startLabel, style: AppTextStyles.chart(color: muted)),
              const Spacer(),
              Text(endLabel, style: AppTextStyles.chart(color: muted)),
            ],
          ),
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            rangeThumbShape: const RoundRangeSliderThumbShape(enabledThumbRadius: 7),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
            trackHeight: 3,
            activeTrackColor: primary,
            inactiveTrackColor: muted.withValues(alpha: 0.25),
            thumbColor: primary,
          ),
          child: RangeSlider(
            values: RangeValues(start.clamp(0, maxIndex), end.clamp(0, maxIndex)),
            min: 0,
            max: maxIndex,
            divisions: maxIndex < 2 ? null : maxIndex.round().clamp(2, 400),
            onChanged: (v) {
              if (v.end - v.start < minWindow) return;
              onRangeChanged(v.start, v.end);
            },
          ),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _IconBtn(
              tooltip: '左移',
              icon: Icons.chevron_left,
              onPressed: canPanLeft ? onPanLeft : null,
            ),
            _IconBtn(
              tooltip: '缩小（看更长区间）',
              icon: Icons.zoom_out,
              onPressed: canZoomOut ? onZoomOut : null,
            ),
            _IconBtn(
              tooltip: '复位全览',
              icon: Icons.restart_alt,
              onPressed: onReset,
            ),
            _IconBtn(
              tooltip: '放大（看更短区间）',
              icon: Icons.zoom_in,
              onPressed: canZoomIn ? onZoomIn : null,
            ),
            _IconBtn(
              tooltip: '右移',
              icon: Icons.chevron_right,
              onPressed: canPanRight ? onPanRight : null,
            ),
          ],
        ),
      ],
    );
  }
}

class _IconBtn extends StatelessWidget {
  const _IconBtn({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      visualDensity: VisualDensity.compact,
      iconSize: 20,
      onPressed: onPressed,
      icon: Icon(icon),
    );
  }
}

NavPoint _enrichedPoint(List<NavPoint> points, int i) {
  final p = points[i];
  if (p.changePercent != null) return p;
  if (i > 0 && points[i - 1].value != 0) {
    final chg = (p.value - points[i - 1].value) / points[i - 1].value * 100;
    return NavPoint(date: p.date, value: p.value, changePercent: chg);
  }
  return NavPoint(date: p.date, value: p.value, changePercent: 0);
}

class IntradayLineChart extends StatelessWidget {
  const IntradayLineChart({super.key, required this.points, this.onScrub});

  final List<IntradayPoint> points;
  final ChartScrubCallback? onScrub;

  @override
  Widget build(BuildContext context) {
    if (points.length < 2) {
      return const Center(child: Text('暂无分时估值（非交易时段或接口无数据）'));
    }
    return NavLineChart(
      points: FundDetailUtil.intradayToNavPoints(points),
      isIntraday: true,
      onScrub: onScrub,
    );
  }
}
