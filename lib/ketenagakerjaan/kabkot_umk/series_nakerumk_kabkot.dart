import 'package:bps_cilacap/Icons/back_icons_icons.dart';
import 'package:bps_cilacap/ketenagakerjaan/kabkot_umk/body_nakerumk_kabkot.dart';
import 'package:flutter/material.dart';
import 'package:bps_cilacap/ketenagakerjaan/kabkot_umk/body_grafik_kenaikanumk_kabkota.dart';
import 'package:bps_cilacap/ketenagakerjaan/kabkot_umk/body_grafik_nakerumk_kabkota.dart';
import 'package:flutter_speed_dial/flutter_speed_dial.dart';
class SeriesNakerUmkkabkot extends StatefulWidget {
  const SeriesNakerUmkkabkot({super.key});

  @override
  State<SeriesNakerUmkkabkot> createState() => _SeriesNakerUmkkabkot();
}

class _SeriesNakerUmkkabkot extends State<SeriesNakerUmkkabkot> {
  @override
  Widget build(BuildContext context) {
    final screenHeight =
        MediaQuery.of(context).size.height -
        MediaQuery.of(context).padding.top -
        MediaQuery.of(context).padding.bottom;
    final screenWidth = MediaQuery.of(context).size.width;
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          "UMK Kab/Kota di Jawa Tengah",
          style: TextStyle(fontSize: 16, color: Colors.white),
        ),
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        leading: IconButton(
          onPressed: () {
            Navigator.pop(context);
          },
          icon: const Center(child: Icon(BackIcons.circle_arrow, size: 40)),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(2),
        children: [
          Container(
            height: 74,
            color: Colors.black,
            child: const Column(
              children: [
                Text(
                  'Upah Minimum Kabupaten/Kota (UMK) di Provinsi Jawa Tengah',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                  textAlign: TextAlign.center,
                ),
                Text(
                  'geser tabel/kolom untuk melihat kolom/baris lainnya',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.normal,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          Container(
            color: Colors.transparent,
            height: screenHeight,
            width: screenWidth,
            child: const Column(
              children: [
                Flexible(
                  fit: FlexFit.tight,
                  flex: 24,
                  child: BodyNakerumkKabkot(),
                ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.miniEndFloat,
        floatingActionButton: SpeedDial(
        mini: true,
        elevation: 2,
        //visible: true,
        foregroundColor: Colors.blue,
        direction: SpeedDialDirection.up,
        closeManually: false,
        children: [
          SpeedDialChild(
            backgroundColor: Colors.greenAccent,
            child: const Icon(Icons.bar_chart),
            onTap: () {
              Navigator.push(
                context,
                CustomPageRoute(
                  child: const BodyGrafikNakerumkkabkot(),
                  direction: AxisDirection.left,
                ),
              );
            },
            label: 'UMK Kab/Kota',
            labelBackgroundColor: Colors.black,
            labelStyle: const TextStyle(color: Colors.white, fontSize: 10),
          ),
          SpeedDialChild(
            backgroundColor: Colors.greenAccent,
            child: const Icon(Icons.bar_chart),
            onTap: () {
              Navigator.push(
                context,
                CustomPageRoute(
                  child: const BodyGrafikKenaikanumkkabkot(),
                  direction: AxisDirection.left,
                ),
              );
            },
            label: 'Kenaikan UMK',
            labelBackgroundColor: Colors.black,
            labelStyle: const TextStyle(color: Colors.white, fontSize: 10),
          ),
        ],
         child: const Icon(Icons.bar_chart),
      ),
    );
  }
}
class CustomPageRoute extends PageRouteBuilder {
  final Widget child;
  final AxisDirection direction;

  CustomPageRoute({required this.child, this.direction = AxisDirection.left})
    : super(
        transitionDuration: const Duration(milliseconds: 200),
        reverseTransitionDuration: const Duration(milliseconds: 200),
        pageBuilder: (context, animation, secondaryAnimation) => child,
      );

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => SlideTransition(
    position: Tween<Offset>(
      begin: getBeginOffset(),
      end: Offset.zero,
    ).animate(animation),
    child: child,
  );

  Offset getBeginOffset() {
    switch (direction) {
      case AxisDirection.up:
        return const Offset(0, 1);
      case AxisDirection.down:
        return const Offset(0, -1);
      case AxisDirection.right:
        return const Offset(-1, 0);
      case AxisDirection.left:
        return const Offset(1, 0);
    }
  }
}