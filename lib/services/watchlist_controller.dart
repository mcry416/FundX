import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/fund_models.dart';
import '../utils/fund_log.dart';
import 'fund_api.dart';

class WatchlistController extends ChangeNotifier {
  WatchlistController({FundApi? api}) : _api = api ?? FundApi();

  static const _storageKey = 'watch_funds_v1';

  final FundApi _api;
  final Map<String, FundValuation> _valuations = {};
  final Set<String> _loadingCodes = {};
  final Map<String, String> _errors = {};

  List<WatchFund> _funds = [];
  bool _ready = false;
  bool _refreshing = false;
  String? _globalError;

  List<WatchFund> get funds => List.unmodifiable(_funds);
  bool get ready => _ready;
  bool get refreshing => _refreshing;
  String? get globalError => _globalError;
  FundApi get api => _api;

  FundValuation? valuationOf(String code) => _valuations[code];
  bool isLoading(String code) => _loadingCodes.contains(code);
  String? errorOf(String code) => _errors[code];

  Future<void> init() async {
    FundLog.i('watchlist init start');
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw != null && raw.isNotEmpty) {
      final list = jsonDecode(raw) as List<dynamic>;
      _funds = list
          .whereType<Map>()
          .map((e) => WatchFund.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    _ready = true;
    FundLog.i('watchlist init done count=${_funds.length} codes=${_funds.map((e) => e.code).toList()}');
    notifyListeners();
    if (_funds.isNotEmpty) {
      await refreshAll();
    }
  }

  Future<void> addFund(String code) async {
    final c = code.trim();
    FundLog.i('addFund start input="$code" trimmed="$c" existing=${_funds.map((e) => e.code).toList()}');
    if (_funds.any((f) => f.code == c)) {
      FundLog.e('addFund rejected: already exists $c');
      throw FundApiException('基金 $c 已在自选中');
    }
    try {
      final valuation = await _api.fetchValuation(c);
      _funds = [..._funds, WatchFund(code: valuation.code, name: valuation.name)];
      _valuations[valuation.code] = valuation;
      _errors.remove(valuation.code);
      await _persist();
      notifyListeners();
      FundLog.i('addFund success code=${valuation.code} name=${valuation.name} total=${_funds.length}');
    } catch (e, st) {
      FundLog.e('addFund failed code=$c', error: e, stack: st);
      rethrow;
    }
  }

  Future<void> removeFund(String code) async {
    _funds = _funds.where((f) => f.code != code).toList();
    _valuations.remove(code);
    _errors.remove(code);
    await _persist();
    notifyListeners();
  }

  Future<void> refreshAll() async {
    if (_funds.isEmpty) return;
    _refreshing = true;
    _globalError = null;
    notifyListeners();

    try {
      await Future.wait(_funds.map((f) => _refreshOne(f.code)));
    } catch (e) {
      _globalError = e.toString();
    } finally {
      _refreshing = false;
      notifyListeners();
    }
  }

  Future<void> _refreshOne(String code) async {
    _loadingCodes.add(code);
    notifyListeners();
    try {
      final v = await _api.fetchValuation(code);
      _valuations[code] = v;
      _errors.remove(code);
      // 同步纠正名称
      final idx = _funds.indexWhere((f) => f.code == code);
      if (idx >= 0 && _funds[idx].name != v.name) {
        _funds = [..._funds];
        _funds[idx] = WatchFund(code: v.code, name: v.name);
        await _persist();
      }
    } catch (e) {
      _errors[code] = e.toString();
    } finally {
      _loadingCodes.remove(code);
    }
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_funds.map((f) => f.toJson()).toList());
    await prefs.setString(_storageKey, encoded);
  }
}
