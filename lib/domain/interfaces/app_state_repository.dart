/// アプリ状態の永続化抽象インターフェース。
///
/// 具体的な実装は [JsonFileAppStateRepository] および [SharedPrefsAppStateRepository] が提供する。
import '../models/app_state.dart';

/// 永続化の抽象
abstract class AppStateRepository {
  /// 永続化ストレージからアプリ状態を読み込む
  Future<AppState> load();

  /// アプリ状態を永続化ストレージに保存する
  Future<void> save(AppState state);
}
