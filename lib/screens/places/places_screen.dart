import 'package:material_ui/material_ui.dart';

import '../../data/adhkar_data.dart';
import '../../data/places.dart';
import '../../l10n/strings.dart';
import '../../services/settings_service.dart';
import '../../services/system_service.dart';
import '../../theme/app_theme.dart';
import '../adhkar/adhkar_list_screen.dart';
import '../adhkar/adhkar_menu_screen.dart';
import '../settings/car_dua_screen.dart';
import '../../widgets/app_bar.dart';
import '../../widgets/mini_player.dart';

/// «تذكير بالأماكن»: السيارة والبيت والمسجد بمكان واحد.
/// البيت والمسجد بدكّة وحدة، بدون موقع وبدون أي إذن.
class PlacesScreen extends StatelessWidget {
  const PlacesScreen({super.key});

  void _open(BuildContext context, AdhkarCategory c) {
    AppScope.read(context).setLastAdhkarId(c.id);
    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => AdhkarListScreen(category: c)));
  }

  void _openCar(BuildContext context) {
    if (SystemService.android) {
      Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => const CarDuaScreen()));
    } else {
      AdhkarMenuScreen.open(context, 'travel');
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget section(String titleKey, IconData icon, List<Widget> tiles) => Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              leading: Icon(icon, color: AppColors.primary, size: 30),
              title: Text(
                context.tr(titleKey),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            ...tiles,
          ],
        ),
      ),
    );

    Widget item(AdhkarCategory c, IconData icon) => ListTile(
      key: ValueKey(c.id),
      leading: Icon(icon),
      title: Text(c.titleFor(context.isAr)),
      subtitle: Text(c.subtitleFor(context.isAr)),
      trailing: const Icon(Icons.chevron_right_rounded),
      onTap: () => _open(context, c),
    );

    return Scaffold(
      bottomNavigationBar: const PlayerBar(),
      appBar: JAppBar(title: Text(context.tr('places_title'))),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 30),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 6),
            child: Text(
              context.tr('places_note'),
              style: const TextStyle(fontSize: 15, height: 1.6),
            ),
          ),
          section('places_car', Icons.directions_car_rounded, [
            ListTile(
              key: const ValueKey('place_car'),
              leading: const Icon(Icons.bluetooth_rounded),
              title: Text(context.tr('places_car_open')),
              subtitle: Text(context.tr('places_car_sub')),
              trailing: const Icon(Icons.chevron_right_rounded),
              onTap: () => _openCar(context),
            ),
          ]),
          section('places_home', Icons.home_rounded, [
            item(kPlaceHome[0], Icons.logout_rounded),
            item(kPlaceHome[1], Icons.login_rounded),
          ]),
          section('places_mosque', Icons.mosque_rounded, [
            item(kPlaceMosque[0], Icons.directions_walk_rounded),
            item(kPlaceMosque[1], Icons.login_rounded),
            item(kPlaceMosque[2], Icons.logout_rounded),
          ]),
        ],
      ),
    );
  }
}
