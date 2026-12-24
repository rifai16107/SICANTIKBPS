
import 'package:bps_cilacap/homescreen_menu/ketenagakerjaan/kabkot_umk/nakerumk_kabkot.dart';
import 'package:flutter/material.dart';


class BodyNakerumkKabkot extends StatefulWidget {
  const BodyNakerumkKabkot({super.key});

  @override
  State<BodyNakerumkKabkot> createState() => _BodyNakerumkKabkot();
}

class _BodyNakerumkKabkot extends State<BodyNakerumkKabkot> {
  @override
  Widget build(BuildContext context) {
    var screenHeight =
        MediaQuery.of(context).size.height -
        MediaQuery.of(context).padding.bottom -
        MediaQuery.of(context).padding.top;
    var screenWidth = MediaQuery.of(context).size.width;
    return SafeArea(
      child: Scaffold(
        body: ListView(
          children: [
            Column(
              children: <Widget>[
                SizedBox(
                  height: screenHeight * 0.76,
                  width: screenWidth,
                  child: const Column(
                    children: [Flexible(child: NakerkabkotUmk())],
                  ),
                ),
                
              ],
            ),
            
          ],
        ),
        
      ),
    );
  }
}
