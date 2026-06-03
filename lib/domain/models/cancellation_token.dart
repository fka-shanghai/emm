/// ストリーム処理のキャンセルを通知するトークン
class CancellationToken {
  bool _cancelled = false;

  bool get isCancelled => _cancelled;

  /// キャンセルを要求する
  void cancel() {
    _cancelled = true;
  }
}
