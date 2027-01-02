import 'package:bps_cilacap/homescreen_menu/pertanian/pertanian_cilacap/pertanian_horti_semusim_a.dart';
import 'package:bps_cilacap/homescreen_menu/pertanian/pertanian_cilacap/pertanian_horti_semusim_b.dart';
import 'package:bps_cilacap/restAPI/repository_pertanian_horti_semusim.dart';
import 'package:flutter/material.dart';

class BodySeriesHortiSemusim extends StatefulWidget {
  const BodySeriesHortiSemusim({super.key});

  @override
  State<BodySeriesHortiSemusim> createState() => _BodySeriesHortiSemusimState();
}

class _BodySeriesHortiSemusimState extends State<BodySeriesHortiSemusim> {
  final RepositoryPertanianHortiSemusim _repositoryPertanian =
      RepositoryPertanianHortiSemusim();
  late final Future<dynamic> _future = _repositoryPertanian.getData();

  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const Center(child: Text('error'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator(strokeWidth: 2));
        }

        const labels = <String>[
          'Luas Panen',
          'Produksi',
        ];

        const pages = <Widget>[
          PertanianHortiSemusimA(),
          PertanianHortiSemusimB(),
        ];

        final int safeIndex = _selectedIndex.clamp(0, labels.length - 1);

        return Scaffold(
          backgroundColor: Colors.white,
          body: Column(
            children: [
              Container(
                width: double.infinity,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(bottom: BorderSide(color: Color(0xFFE0E0E0))),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                child: Row(
                  children: [
                    const Text(
                      'Indikator',
                      style: TextStyle(
                        color: Color(0xFF212121),
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(width: 14),
                    DropdownButtonHideUnderline(
                      child: DropdownButton<int>(
                        value: safeIndex,
                        dropdownColor: const Color(0xFFF9F4FA),
                        elevation: 4,
                        borderRadius: BorderRadius.circular(4),
                        iconEnabledColor: const Color(0xFF424242),
                        style: const TextStyle(
                          color: Color(0xFF212121),
                          fontWeight: FontWeight.w400,
                          fontSize: 13.5,
                        ),
                        selectedItemBuilder: (context) => List.generate(
                          labels.length,
                          (i) => Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              labels[i],
                              style: const TextStyle(
                                color: Color(0xFF212121),
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                        ),
                        items: List.generate(labels.length, (i) {
                          final isSelected = i == safeIndex;
                          return DropdownMenuItem<int>(
                            value: i,
                            child: Container(
                              width: 140,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 10,
                              ),
                              color: isSelected
                                  ? const Color(0xFFDCD6DE)
                                  : Colors.transparent,
                              child: Text(
                                labels[i],
                                style: const TextStyle(
                                  color: Color(0xFF212121),
                                  fontSize: 14,
                                ),
                              ),
                            ),
                          );
                        }),
                        onChanged: (val) {
                          if (val == null) return;
                          setState(() => _selectedIndex = val);
                        },
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: IndexedStack(
                  index: safeIndex,
                  children: pages,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}