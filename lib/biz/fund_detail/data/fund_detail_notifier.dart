import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/service/fund_api.dart';
import '../../../common/util/fund_log.dart';
import '../service/fund_detail_service.dart';
import 'fund_detail_state.dart';

final fundDetailProvider = NotifierProvider.autoDispose
    .family<FundDetailNotifier, FundDetailState, String>(FundDetailNotifier.new);

class FundDetailNotifier extends Notifier<FundDetailState> {
  FundDetailNotifier(this.code);

  final String code;

  FundDetailService get _service => ref.read(fundDetailServiceProvider);

  @override
  FundDetailState build() {
    Future.microtask(load);
    return FundDetailState.initial();
  }

  Future<void> load() async {
    FundLog.i('fundDetail load code=$code');
    state = state.copyWith(loading: true, clearError: true);
    try {
      final data = await _service.fetchAll(code);
      state = FundDetailState(
        loading: false,
        valuation: data.valuation,
        history: data.history,
        intraday: data.intraday,
      );
      FundLog.i(
        'fundDetail load ok history=${data.history.length} intraday=${data.intraday.length}',
      );
    } catch (e, st) {
      FundLog.e('fundDetail load failed', error: e, stack: st);
      state = FundDetailState(
        loading: false,
        error: e is FundApiException ? e.message : e.toString(),
      );
    }
  }
}
