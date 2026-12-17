import 'package:flutter_test/flutter_test.dart';
import 'package:player_session/src/media_player_widget_update_plan.dart';

void main() {
  test('widget update plan collects actions', () {
    final actions = MediaPlayerWidgetUpdatePlan.plan(
      previousPath: 'a',
      nextPath: 'b',
      previousLoop: false,
      nextLoop: true,
      previousController: Object(),
      nextController: Object(),
    );
    expect(
      actions,
      containsAll([
        MediaPlayerWidgetUpdateAction.reloadSource,
        MediaPlayerWidgetUpdateAction.updateLoopMode,
        MediaPlayerWidgetUpdateAction.rebindController,
      ]),
    );
    expect(
      MediaPlayerWidgetUpdatePlan.plan(
        previousPath: 'a',
        nextPath: 'a',
        previousLoop: true,
        nextLoop: true,
        previousController: null,
        nextController: null,
      ),
      isEmpty,
    );
  });
}
