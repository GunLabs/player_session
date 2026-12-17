import 'package:flutter_test/flutter_test.dart';
import 'package:player_session/src/media_player_controls_visibility.dart';

void main() {
  test('starts visible; hide/show updates flag', () {
    final v = MediaPlayerControlsVisibility();
    expect(v.visible, isTrue);

    var hideCount = 0;
    v.hide(canUpdate: () => true, onHide: () => hideCount++);
    expect(v.visible, isFalse);
    expect(hideCount, 1);

    var showCount = 0;
    v.keepVisible(canUpdate: () => true, onShow: () => showCount++);
    expect(v.visible, isTrue);
    expect(showCount, 1);

    // 已 visible 再 keep 不重复 onShow
    v.keepVisible(canUpdate: () => true, onShow: () => showCount++);
    expect(showCount, 1);

    v.dispose();
  });

  test('canUpdate false skips hide/show', () {
    final v = MediaPlayerControlsVisibility();
    v.hide(canUpdate: () => false, onHide: () => fail('should not hide'));
    expect(v.visible, isTrue);
    v.visible = false;
    v.keepVisible(canUpdate: () => false, onShow: () => fail('should not show'));
    expect(v.visible, isFalse);
    v.dispose();
  });

  test('scheduleHide fires when shouldHide true', () async {
    final v = MediaPlayerControlsVisibility(
      hideDelay: const Duration(milliseconds: 20),
    );
    var hid = 0;
    v.scheduleHide(shouldHide: () => true, hide: () => hid++);
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(hid, 1);
    v.dispose();
  });
}
