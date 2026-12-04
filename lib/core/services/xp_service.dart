import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'supabase_service.dart';

class XpState {
  final int xp;
  final int level;

  const XpState({required this.xp, required this.level});

  int get xpInCurrentLevel => xp % 100;
  int get xpForNextLevel => 100;
  double get progress => xpInCurrentLevel / 100.0;
}

class XpService {
  XpService._();
  static final XpService instance = XpService._();

  static const _xpKey = 'hoczita_user_xp';
  static const _levelKey = 'hoczita_user_level';

  final ValueNotifier<XpState> notifier =
      ValueNotifier<XpState>(const XpState(xp: 0, level: 1));

  static int computeLevel(int xp) => (xp ~/ 100) + 1;

  Future<XpState> loadXp() async {
    final prefs = await SharedPreferences.getInstance();
    int localXp = prefs.getInt(_xpKey) ?? 0;
    int localLevel = prefs.getInt(_levelKey) ?? computeLevel(localXp);

    final supabase = SupabaseService.instance;
    if (!supabase.isOfflineDemoMode && supabase.isConfigured) {
      try {
        final userId = supabase.client.auth.currentUser?.id;
        if (userId != null) {
          final data = await supabase.client
              .from('profiles')
              .select('xp, level')
              .eq('id', userId)
              .maybeSingle();
          if (data != null) {
            final remoteXp = (data['xp'] as num?)?.toInt() ?? 0;
            final remoteLevel =
                (data['level'] as num?)?.toInt() ?? computeLevel(remoteXp);
            if (remoteXp >= localXp) {
              localXp = remoteXp;
              localLevel = remoteLevel;
              await prefs.setInt(_xpKey, localXp);
              await prefs.setInt(_levelKey, localLevel);
            }
          }
        }
      } catch (e) {
        debugPrint('XpService.loadXp error: $e');
      }
    }

    final state = XpState(xp: localXp, level: localLevel);
    notifier.value = state;
    return state;
  }

  Future<XpState> addXp(int amount, {String? reason}) async {
    if (amount <= 0) return notifier.value;

    final prefs = await SharedPreferences.getInstance();
    final currentXp = prefs.getInt(_xpKey) ?? notifier.value.xp;
    int newXp = currentXp + amount;
    int newLevel = computeLevel(newXp);

    await prefs.setInt(_xpKey, newXp);
    await prefs.setInt(_levelKey, newLevel);

    final supabase = SupabaseService.instance;
    if (!supabase.isOfflineDemoMode && supabase.isConfigured) {
      try {
        final userId = supabase.client.auth.currentUser?.id;
        if (userId != null) {
          final res = await supabase.client.rpc(
            'add_user_xp',
            params: {'p_user_id': userId, 'p_amount': amount},
          );
          if (res is List && res.isNotEmpty) {
            final row = res.first as Map<String, dynamic>;
            newXp = (row['xp'] as num?)?.toInt() ?? newXp;
            newLevel = (row['level'] as num?)?.toInt() ?? computeLevel(newXp);
            await prefs.setInt(_xpKey, newXp);
            await prefs.setInt(_levelKey, newLevel);
          }
        }
      } catch (e) {
        debugPrint('XpService.addXp remote error ($reason): $e');
      }
    }

    final state = XpState(xp: newXp, level: newLevel);
    notifier.value = state;
    return state;
  }
}
