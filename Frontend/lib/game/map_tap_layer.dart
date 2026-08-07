import 'package:flame/components.dart';
import 'package:flame/events.dart';

import '../models/territory.dart';

class MapTapLayer extends Component with TapCallbacks {
  MapTapLayer({required this.territories, required this.onTerritorySelected});

  final List<TerritoryUI> territories;
  final void Function(TerritoryUI? territory) onTerritorySelected;

  @override
  bool containsLocalPoint(Vector2 point) {
    // This layer handles taps anywhere on the map/world.
    return true;
  }

  @override
  void onTapUp(TapUpEvent event) {
    TerritoryUI? selected;

    // event.localPosition is already in map-world coordinates because
    // this component is a child of mapWorld.
    for (final territory in territories.reversed) {
      if (territory.contains(event.localPosition)) {
        selected = territory;
        break;
      }
    }

    onTerritorySelected(selected);
  }
}
