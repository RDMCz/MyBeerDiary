import "package:flutter/material.dart";
import "package:my_beer_diary/common.dart";
import "package:my_beer_diary/data.dart";
import "package:my_beer_diary/dialog/beer_consumption_dialog.dart";
import "package:my_beer_diary/logic/alcohol.dart";
import "package:my_beer_diary/logic/cz.dart";
import "package:my_beer_diary/model/beer.dart";
import "package:my_beer_diary/model/beer_consumption.dart";
import "package:my_beer_diary/model/event.dart";
import "package:my_beer_diary/model/tag.dart";
import "package:my_beer_diary/model/user_settings.dart";
import "package:my_beer_diary/screen/event_stats_screen.dart";
import "package:my_beer_diary/widget/card/beer_consumption_card.dart";
import "package:my_beer_diary/widget/svg_icon_with_text.dart";
import "package:my_beer_diary/widget/svg_icon.dart";
import "package:provider/provider.dart";

class EventScreen extends StatelessWidget {
  final Event event;
  final Tag? tag;

  const EventScreen({super.key, required this.event, required this.tag});

  @override
  Widget build(BuildContext context) {
    const bottomBarHeight = 112.0;
    const permilleWarningHeight = 48.0;

    const eventStatTextStyle = TextStyle(
      fontWeight: FontWeight.bold,
      fontSize: 18.0,
    );

    // We have to do this for total price and total beers to update at the bottom of this screen
    final events = context.watch<EventNotifier>().itemMap;
    // (Fallback to maybe outdated event, shouldn't happen)
    final freshEvent = events[event.id] ?? event;

    final beers = context.watch<BeerNotifier>().itemMap;

    final beerConsumptions = context
        .watch<BeerConsumptionNotifier>()
        .itemsForEvent(freshEvent.id);

    // Read is enough, no need to watch, because user settings cannot be changed from this screen or its children
    final userSettings = context.read<UserSettingsNotifier>().value;

    final stats = eventStats(
      beers: beers,
      beerConsumptions: beerConsumptions,
      userSettings: userSettings,
    );

    final doShowPermilleWarning =
        userSettings.isPermilleWarningEnabled &&
        stats != null &&
        stats.currentPermille >= userSettings.permilleWarningValue;

    return Scaffold(
      appBar: AppBar(title: Text(freshEvent.toDisplayString(tag))),
      // = Body with beerConsumption card list =
      body: ListView.builder(
        reverse: true,
        padding: CardListCommon.horizontalPaddingOnly,
        itemCount: beerConsumptions.length,
        itemBuilder: (_, int idxR) {
          final idx = beerConsumptions.length - 1 - idxR;
          return Padding(
            padding: CardListCommon.itemPadding,
            child: BeerConsumptionCard(
              beer: beers[beerConsumptions[idx].beerId] ?? Beer.unknownBeer,
              beerConsumption: beerConsumptions[idx],
            ),
          );
        },
      ),
      // = Bottom bar with stats and FAB; also shows permille warning if necessary =
      bottomNavigationBar: BottomAppBar(
        padding: EdgeInsets.zero,
        color: Color(0xfff4f1e7),
        height: doShowPermilleWarning
            ? bottomBarHeight + permilleWarningHeight
            : bottomBarHeight,
        child: Column(
          children: [
            // = Permille warning =
            if (doShowPermilleWarning)
              Container(
                width: double.infinity,
                height: permilleWarningHeight,
                color: Colors.red,
                padding: CardListCommon.horizontalPaddingOnly,
                child: Row(
                  children: [
                    Icon(Icons.warning_amber_rounded, color: Colors.white),
                    Text(
                      " Varování, aktuální promile: ${stats.currentPermille.toStringAsFixed(2)} ‰",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16.0,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            // = Main bottom bar content =
            Padding(
              padding: EdgeInsets.symmetric(vertical: 12.0, horizontal: 16.0),
              child: Row(
                children: [
                  // = Stats =
                  Column(
                    spacing: 4,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SvgIconWithText(
                        icon: SvgIcons.beer,
                        text:
                            "${freshEvent.totalBeers} ${beerDeclension(freshEvent.totalBeers)}",
                        textStyle: eventStatTextStyle,
                      ),
                      SvgIconWithText(
                        icon: SvgIcons.money,
                        text: "${freshEvent.totalCost} Kč",
                        textStyle: eventStatTextStyle,
                      ),
                      SvgIconWithText(
                        icon: SvgIcons.permille,
                        text:
                            "${stats != null ? stats.maxPermille.toStringAsFixed(2) : 0} max. promile",
                        textStyle: eventStatTextStyle,
                      ),
                    ],
                  ),
                  Spacer(),
                  // = FAB =
                  Padding(
                    padding: EdgeInsets.only(top: 21),
                    child: FloatingActionButton.small(
                      heroTag: "eventfab1",
                      backgroundColor: stats != null
                          ? appColorPrimaryContainer
                          : appColorDisabledFAB,
                      onPressed: stats == null
                          ? null
                          : () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => EventStatsScreen(
                                    event: freshEvent,
                                    stats: stats,
                                    beers: beers,
                                  ),
                                ),
                              );
                            },
                      child: Icon(Icons.equalizer),
                    ),
                  ),
                  SizedBox(width: 20),
                  SizedBox(
                    width: 72,
                    height: 72,
                    child: FittedBox(
                      child: FloatingActionButton(
                        heroTag: "eventfab2",
                        onPressed: () async {
                          final result = await showDialog(
                            context: context,
                            builder: (_) => BeerConsumptionDialog(
                              eventId: freshEvent.id,
                              beer: null,
                              beerConsumption: null,
                            ),
                          );
                          if (result ?? false) {
                            if (context.mounted) {
                              await context
                                  .read<BeerConsumptionNotifier>()
                                  .refresh();
                            }
                            if (context.mounted) {
                              await context.read<EventNotifier>().refresh();
                            }
                          }
                        },
                        child: Icon(Icons.add),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
