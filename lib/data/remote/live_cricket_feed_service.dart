import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/config/app_config.dart';

class WorldLiveMatch {
  const WorldLiveMatch({
    required this.id,
    required this.name,
    required this.matchType,
    required this.status,
    required this.venue,
    required this.date,
    required this.teams,
    required this.scores,
    required this.matchStarted,
    required this.matchEnded,
  });

  final String id;
  final String name;
  final String matchType; // t20, odi, test
  final String status;
  final String venue;
  final String date;
  final List<String> teams;
  final List<WorldInningsScore> scores;
  final bool matchStarted;
  final bool matchEnded;

  bool get isLive => matchStarted && !matchEnded;

  String get category {
    final lower = name.toLowerCase();
    if (lower.contains('ipl') ||
        lower.contains('indian premier') ||
        lower.contains('big bash') ||
        lower.contains('bbl') ||
        lower.contains('psl') ||
        lower.contains('cpl') ||
        lower.contains('sa20') ||
        lower.contains('ilt20') ||
        lower.contains('wpl') ||
        lower.contains('hundred')) {
      return 'League';
    }
    return 'International';
  }

  factory WorldLiveMatch.fromJson(Map<String, dynamic> json) {
    final rawTeams = json['teams'] as List<dynamic>? ?? const [];
    final rawScores = json['score'] as List<dynamic>? ?? const [];
    return WorldLiveMatch(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? 'Cricket Match',
      matchType: (json['matchType']?.toString() ?? '').toUpperCase(),
      status: json['status']?.toString() ?? '',
      venue: json['venue']?.toString() ?? '',
      date: json['date']?.toString() ?? '',
      teams: rawTeams.map((e) => e.toString()).toList(),
      scores: rawScores
          .whereType<Map<dynamic, dynamic>>()
          .map((s) => WorldInningsScore.fromJson(Map<String, dynamic>.from(s)))
          .toList(),
      matchStarted: json['matchStarted'] == true,
      matchEnded: json['matchEnded'] == true,
    );
  }
}

class WorldInningsScore {
  const WorldInningsScore({
    required this.inning,
    required this.runs,
    required this.wickets,
    required this.overs,
  });

  final String inning;
  final int runs;
  final int wickets;
  final String overs;

  factory WorldInningsScore.fromJson(Map<String, dynamic> json) =>
      WorldInningsScore(
        inning: json['inning']?.toString() ?? '',
        runs: (json['r'] as num?)?.toInt() ?? 0,
        wickets: (json['w'] as num?)?.toInt() ?? 0,
        overs: json['o']?.toString() ?? '0',
      );
}

class WorldFeedState {
  const WorldFeedState({
    this.apiKey = '',
    this.matches = const [],
    this.isLoading = false,
    this.error,
    this.lastUpdated,
  });

  final String apiKey;
  final List<WorldLiveMatch> matches;
  final bool isLoading;
  final String? error;
  final DateTime? lastUpdated;

  bool get hasKey => apiKey.trim().isNotEmpty;

  WorldFeedState copyWith({
    String? apiKey,
    List<WorldLiveMatch>? matches,
    bool? isLoading,
    String? error,
    bool clearError = false,
    DateTime? lastUpdated,
  }) =>
      WorldFeedState(
        apiKey: apiKey ?? this.apiKey,
        matches: matches ?? this.matches,
        isLoading: isLoading ?? this.isLoading,
        error: clearError ? null : (error ?? this.error),
        lastUpdated: lastUpdated ?? this.lastUpdated,
      );
}

/// Real live International, IPL, and Big Bash League feed backed by
/// CricketData.org (`api.cricapi.com`). Zero fake scores are ever fabricated.
class WorldCricketFeedNotifier extends Notifier<WorldFeedState> {
  static const _storageKey = 'cricpulse_cricket_api_key_v1';

  @override
  WorldFeedState build() {
    _init();
    return WorldFeedState(apiKey: AppConfig.cricketApiKey);
  }

  Future<void> _init() async {
    String key = AppConfig.cricketApiKey.trim();
    if (key.isEmpty) {
      try {
        final prefs = await SharedPreferences.getInstance();
        key = (prefs.getString(_storageKey) ?? '').trim();
      } catch (_) {
        // Ignore storage error
      }
    }
    state = state.copyWith(apiKey: key);
    if (key.isNotEmpty) {
      await refresh();
    }
  }

  Future<void> saveApiKey(String key) async {
    final clean = key.trim();
    try {
      final prefs = await SharedPreferences.getInstance();
      if (clean.isEmpty) {
        await prefs.remove(_storageKey);
      } else {
        await prefs.setString(_storageKey, clean);
      }
    } catch (_) {
      // Non-fatal
    }
    state = WorldFeedState(apiKey: clean);
    if (clean.isNotEmpty) {
      await refresh();
    }
  }

  Future<void> refresh() async {
    final key = state.apiKey.trim();
    if (key.isEmpty) return;

    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final uri = Uri.parse(
        'https://api.cricapi.com/v1/currentMatches?apikey=${Uri.encodeQueryComponent(key)}&offset=0',
      );
      final res = await http.get(uri).timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) {
        state = state.copyWith(
          isLoading: false,
          error: 'Could not reach live feed (HTTP ${res.statusCode}).',
        );
        return;
      }
      final body = jsonDecode(res.body) as Map<String, dynamic>;
      if (body['status']?.toString() != 'success') {
        final reason = body['reason']?.toString() ?? 'Invalid API key or daily limit reached.';
        state = state.copyWith(
          isLoading: false,
          error: reason,
        );
        return;
      }
      final rawList = body['data'] as List<dynamic>? ?? const [];
      final parsed = rawList
          .whereType<Map<dynamic, dynamic>>()
          .map((m) => WorldLiveMatch.fromJson(Map<String, dynamic>.from(m)))
          .toList()
        ..sort((a, b) {
          // Put live matches first, then upcoming, then ended
          if (a.isLive != b.isLive) return a.isLive ? -1 : 1;
          if (a.matchEnded != b.matchEnded) return a.matchEnded ? 1 : -1;
          return a.name.compareTo(b.name);
        });

      state = state.copyWith(
        isLoading: false,
        matches: parsed,
        lastUpdated: DateTime.now(),
        clearError: true,
      );
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: 'Unable to load live matches right now. Check your internet or API key.',
      );
    }
  }
}

final worldCricketFeedProvider =
    NotifierProvider<WorldCricketFeedNotifier, WorldFeedState>(
  WorldCricketFeedNotifier.new,
);
