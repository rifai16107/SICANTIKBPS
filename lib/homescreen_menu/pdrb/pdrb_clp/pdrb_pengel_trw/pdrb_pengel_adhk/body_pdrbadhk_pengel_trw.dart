import 'dart:async';
import 'dart:convert';
import 'package:bps_cilacap/homescreen_menu/pdrb/pdrb_clp/pdrb_pengel_trw/pdrb_pengel_adhk/pdrbadhk_pengel_trw_a.dart';
import 'package:bps_cilacap/homescreen_menu/pdrb/pdrb_clp/pdrb_pengel_trw/pdrb_pengel_adhk/pdrbadhk_pengel_trw_b.dart';
import 'package:bps_cilacap/homescreen_menu/pdrb/pdrb_clp/pdrb_pengel_trw/pdrb_pengel_adhk/pdrbadhk_pengel_trw_c.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class RepositoryPdrbadhkPengelTrw {
  final _baseURL = 'https://bps-3301-asap.my.id/api/pdrb-trw-pengel-adhk';

  Future getData() async {
    try {
      final response = await http.get(Uri.parse(_baseURL));

      if (response.statusCode == 200) {
        var cokk = jsonDecode(response.body);
        return (cokk['data'] as List)
            .map((isipdrb) => ModelPdrbadhkPengelTrw.fromJson(isipdrb))
            .toList();
      }
    } catch (isipdrb) {
      // ignore: avoid_print
      print(isipdrb.toString());
    }
  }
}

// ignore_for_file: non_constant_identifier_names
class ModelPdrbadhkPengelTrw {
  final int id;
  final String komponen;
  final String tahun;

  ModelPdrbadhkPengelTrw({
    required this.id,
    required this.komponen,
    required this.tahun,
  });

  factory ModelPdrbadhkPengelTrw.fromJson(Map<String, dynamic> json) {
    return ModelPdrbadhkPengelTrw(
      id: json['id'],
      komponen: json['komponen'],
      tahun: json['tahun'],
    );
  }
}

class BodyPdrbadhkPengelTrw extends StatefulWidget {
  const BodyPdrbadhkPengelTrw({super.key});

  @override
  State<BodyPdrbadhkPengelTrw> createState() => _BodyPdrbadhkPengelTrwState();
}

class _BodyPdrbadhkPengelTrwState extends State<BodyPdrbadhkPengelTrw> {
  RepositoryPdrbadhkPengelTrw repositoryPdrbadhkPengelTrw =
      RepositoryPdrbadhkPengelTrw();
  @override
  Widget build(BuildContext context) {
    final screenHeight =
        MediaQuery.of(context).size.height -
        MediaQuery.of(context).padding.top -
        MediaQuery.of(context).padding.bottom;
    // ignore: unused_local_variable
    final screenWidth = MediaQuery.of(context).size.width;
    return FutureBuilder(
      future: repositoryPdrbadhkPengelTrw.getData(),
      builder: (context, snapshot) {
        if (snapshot.hasData) {
          List isipdrb = snapshot.data as List;
          return PageView.builder(
            itemCount: 1,
            itemBuilder: (context, index) {
              //tahun 2019-2023
              int tahun1 = int.parse(isipdrb[index = 0].tahun) - 2;
              String thn1 = tahun1.toString();
              int tahun2 = int.parse(isipdrb[index = 7].tahun) - 2;
              String thn2 = '$tahun2*';

              int tahun3 = int.parse(isipdrb[index = 14].tahun) - 2;
              String thn3 = '$tahun3**';

              return DefaultTabController(
                length: 3,
                child: Scaffold(
                  appBar: AppBar(
                    backgroundColor: Colors.white,
                    leading: const Text(
                      " ",
                      style: TextStyle(color: Colors.black),
                    ),
                    toolbarHeight: screenHeight * 0.002,
                    bottom: TabBar(
                      labelColor: Colors.black,
                      unselectedLabelColor: Colors.grey,
                      indicatorColor: Colors.orange,
                      tabs: [
                        Tab(text: thn1),
                        Tab(text: thn2),
                        Tab(text: thn3),
                      ],
                    ),
                  ),
                  body: const TabBarView(
                    children: [
                      PdrbadhkPengelTrwA(),
                      PdrbadhkPengelTrwB(),
                      PdrbadhkPengelTrwC(),
                    ],
                  ),
                ),
              );
            },
          );
        }
        if (snapshot.hasError) {
          return const Text('error');
        } else {
          return const Center(child: CircularProgressIndicator(strokeWidth: 2));
        }
      },
    );
  }
}
