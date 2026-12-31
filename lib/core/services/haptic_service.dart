import 'package:flutter/services.dart';
import 'package:injectable/injectable.dart';

/// Thin injectable wrapper over [HapticFeedback] so state cubits stay decoupled
/// from Flutter platform services.
@lazySingleton
class HapticService {
  void mediumImpact() => HapticFeedback.mediumImpact();
}
