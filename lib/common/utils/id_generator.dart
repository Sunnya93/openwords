import 'package:uuid/uuid.dart';
 
class IdGenerator {
  static const Uuid _uuid = Uuid();

  static String newId() {
    try {
      final id = _uuid.v4();
      if (id.isNotEmpty) return id;
    } catch (_) {}
    // Fallback: timestamp-based random-ish id
    final now = DateTime.now().microsecondsSinceEpoch;
    final rand = (now ^ 0x5f3759df).toRadixString(16);
    return 'id_$now$rand';
  }
} 