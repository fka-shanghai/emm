// タスク 13.2: ペイン幅の永続化テスト
//
// PaneWidthsNotifier の以下の動作を検証する:
// 1. 起動時に appStateProvider から paneWidths を復元する
// 2. updateLeftWidth / updateRightWidth で最小幅クランプが適用される
// 3. debounce(500ms) 後に AppStateNotifier.updatePaneWidths が呼ばれる
//
// Validates: Requirements 8.6

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test/test.dart';

import 'package:emm/domain/interfaces/app_state_repository.dart';
import 'package:emm/domain/models/app_state.dart';
import 'package:emm/domain/models/book_list.dart';
import 'package:emm/viewmodels/providers.dart';

// ---------------------------------------------------------------------------
// フェイクリポジトリ
// ---------------------------------------------------------------------------

/// テスト用のインメモリ AppStateRepository
class FakeAppStateRepository implements AppStateRepository {
  AppState _state;
  int saveCallCount = 0;
  AppState? lastSavedState;

  FakeAppStateRepository(this._state);

  @override
  Future<AppState> load() async => _state;

  @override
  Future<void> save(AppState state) async {
    saveCallCount++;
    lastSavedState = state;
    _state = state;
  }
}

// ---------------------------------------------------------------------------
// ヘルパー
// ---------------------------------------------------------------------------

/// テスト用のデフォルト AppState を生成する
AppState _makeAppState({PaneWidths? paneWidths}) {
  return AppState(
    bookLists: [
      BookList(id: 'list-1', name: 'デフォルト', books: const []),
    ],
    activeBookListId: 'list-1',
    tocMap: const {},
    paneWidths: paneWidths ?? const PaneWidths(),
  );
}

/// ProviderContainer を作成し、appStateProvider のロードを待つ
Future<ProviderContainer> _makeContainer(FakeAppStateRepository repo) async {
  final container = ProviderContainer(
    overrides: [
      appStateRepositoryProvider.overrideWithValue(repo),
    ],
  );
  await container.read(appStateProvider.future);
  return container;
}

// ---------------------------------------------------------------------------
// テスト
// ---------------------------------------------------------------------------

void main() {
  group('PaneWidthsNotifier', () {
    // -----------------------------------------------------------------------
    // 起動時復元
    // -----------------------------------------------------------------------

    test('起動時に appStateProvider から paneWidths を復元する', () async {
      const savedWidths = PaneWidths(
        leftPaneWidth: 250.0,
        rightPaneWidth: 300.0,
      );
      final repo = FakeAppStateRepository(_makeAppState(paneWidths: savedWidths));
      final container = await _makeContainer(repo);
      addTearDown(container.dispose);

      final paneWidths = container.read(paneWidthsProvider);
      expect(paneWidths.leftPaneWidth, equals(250.0));
      expect(paneWidths.rightPaneWidth, equals(300.0));
    });

    test('保存済みデータがない場合はデフォルト値 (200, 220) を使用する', () async {
      final repo = FakeAppStateRepository(_makeAppState());
      final container = await _makeContainer(repo);
      addTearDown(container.dispose);

      final paneWidths = container.read(paneWidthsProvider);
      expect(paneWidths.leftPaneWidth, equals(200.0));
      expect(paneWidths.rightPaneWidth, equals(220.0));
    });

    // -----------------------------------------------------------------------
    // 最小幅クランプ
    // -----------------------------------------------------------------------

    test('updateLeftWidth は 100px 未満の値を 100px にクランプする', () async {
      final repo = FakeAppStateRepository(_makeAppState());
      final container = await _makeContainer(repo);
      // テスト終了前に dispose して debounce タイマーを無効化する
      addTearDown(container.dispose);

      container.read(paneWidthsProvider.notifier).updateLeftWidth(50.0);
      expect(container.read(paneWidthsProvider).leftPaneWidth, equals(100.0));
    });

    test('updateRightWidth は 100px 未満の値を 100px にクランプする', () async {
      final repo = FakeAppStateRepository(_makeAppState());
      final container = await _makeContainer(repo);
      addTearDown(container.dispose);

      container.read(paneWidthsProvider.notifier).updateRightWidth(30.0);
      expect(container.read(paneWidthsProvider).rightPaneWidth, equals(100.0));
    });

    test('updateLeftWidth は 100px 以上の値をそのまま設定する', () async {
      final repo = FakeAppStateRepository(_makeAppState());
      final container = await _makeContainer(repo);
      addTearDown(container.dispose);

      container.read(paneWidthsProvider.notifier).updateLeftWidth(350.0);
      expect(container.read(paneWidthsProvider).leftPaneWidth, equals(350.0));
    });

    test('updateRightWidth は 100px 以上の値をそのまま設定する', () async {
      final repo = FakeAppStateRepository(_makeAppState());
      final container = await _makeContainer(repo);
      addTearDown(container.dispose);

      container.read(paneWidthsProvider.notifier).updateRightWidth(400.0);
      expect(container.read(paneWidthsProvider).rightPaneWidth, equals(400.0));
    });

    test('updateLeftWidth は右ペイン幅を変更しない', () async {
      const savedWidths = PaneWidths(
        leftPaneWidth: 200.0,
        rightPaneWidth: 300.0,
      );
      final repo = FakeAppStateRepository(_makeAppState(paneWidths: savedWidths));
      final container = await _makeContainer(repo);
      addTearDown(container.dispose);

      container.read(paneWidthsProvider.notifier).updateLeftWidth(150.0);
      expect(container.read(paneWidthsProvider).rightPaneWidth, equals(300.0));
    });

    // -----------------------------------------------------------------------
    // debounce 後の永続化
    // -----------------------------------------------------------------------

    test('updateLeftWidth 後 500ms 経過すると AppStateNotifier.updatePaneWidths が呼ばれる',
        () async {
      final repo = FakeAppStateRepository(_makeAppState());
      final container = await _makeContainer(repo);
      addTearDown(container.dispose);

      // 変更前の save 回数を記録（起動時に save は呼ばれない）
      final saveCountBefore = repo.saveCallCount;

      container.read(paneWidthsProvider.notifier).updateLeftWidth(250.0);

      // debounce 前は保存されていない
      expect(repo.saveCallCount, equals(saveCountBefore));

      // 500ms 待機
      await Future<void>.delayed(const Duration(milliseconds: 600));

      // debounce 後に保存される
      expect(repo.saveCallCount, greaterThan(saveCountBefore));
      expect(repo.lastSavedState?.paneWidths.leftPaneWidth, equals(250.0));
    });

    test('500ms 以内に複数回更新した場合は最後の値だけ保存される（debounce）', () async {
      final repo = FakeAppStateRepository(_makeAppState());
      final container = await _makeContainer(repo);
      addTearDown(container.dispose);

      final saveCountBefore = repo.saveCallCount;

      // 短い間隔で複数回更新
      container.read(paneWidthsProvider.notifier).updateLeftWidth(150.0);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      container.read(paneWidthsProvider.notifier).updateLeftWidth(200.0);
      await Future<void>.delayed(const Duration(milliseconds: 100));
      container.read(paneWidthsProvider.notifier).updateLeftWidth(300.0);

      // まだ保存されていない
      expect(repo.saveCallCount, equals(saveCountBefore));

      // 500ms 待機
      await Future<void>.delayed(const Duration(milliseconds: 600));

      // 1回だけ保存され、最後の値が保存される
      expect(repo.saveCallCount, equals(saveCountBefore + 1));
      expect(repo.lastSavedState?.paneWidths.leftPaneWidth, equals(300.0));
    });

    test('updateRightWidth 後 500ms 経過すると保存される', () async {
      final repo = FakeAppStateRepository(_makeAppState());
      final container = await _makeContainer(repo);
      addTearDown(container.dispose);

      final saveCountBefore = repo.saveCallCount;

      container.read(paneWidthsProvider.notifier).updateRightWidth(350.0);

      await Future<void>.delayed(const Duration(milliseconds: 600));

      expect(repo.saveCallCount, greaterThan(saveCountBefore));
      expect(repo.lastSavedState?.paneWidths.rightPaneWidth, equals(350.0));
    });

    // -----------------------------------------------------------------------
    // 永続化後の復元
    // -----------------------------------------------------------------------

    test('保存されたペイン幅は次回起動時に復元される', () async {
      const savedWidths = PaneWidths(
        leftPaneWidth: 180.0,
        rightPaneWidth: 260.0,
      );
      final repo = FakeAppStateRepository(_makeAppState(paneWidths: savedWidths));

      // 1回目の起動
      final container1 = await _makeContainer(repo);
      container1.read(paneWidthsProvider.notifier).updateLeftWidth(320.0);
      await Future<void>.delayed(const Duration(milliseconds: 600));
      container1.dispose();

      // 2回目の起動（同じリポジトリを使用）
      final container2 = await _makeContainer(repo);
      addTearDown(container2.dispose);

      final restoredWidths = container2.read(paneWidthsProvider);
      expect(restoredWidths.leftPaneWidth, equals(320.0));
      // 右ペイン幅は変更していないので元の値が保持される
      expect(restoredWidths.rightPaneWidth, equals(260.0));
    });
  });
}
