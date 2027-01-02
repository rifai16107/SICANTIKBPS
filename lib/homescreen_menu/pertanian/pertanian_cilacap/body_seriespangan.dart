import 'package:bps_cilacap/homescreen_menu/pertanian/pertanian_cilacap/pertanian_pangan_a.dart';
import 'package:bps_cilacap/homescreen_menu/pertanian/pertanian_cilacap/pertanian_pangan_b.dart';
import 'package:bps_cilacap/homescreen_menu/pertanian/pertanian_cilacap/pertanian_pangan_c.dart';
import 'package:bps_cilacap/restAPI/repository_pertanian_pangan.dart';
import 'package:flutter/material.dart';

class BodySeriesPertanianPangan extends StatefulWidget {
  const BodySeriesPertanianPangan({super.key});

  @override
  State<BodySeriesPertanianPangan> createState() =>
      _BodySeriesPertanianPanganState();
}

class _BodySeriesPertanianPanganState extends State<BodySeriesPertanianPangan> {
  final RepositoryPertanianPangan _repositoryPertanian =
      RepositoryPertanianPangan();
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

        final List isipertanian = snapshot.data as List;
        if (isipertanian.length <= 16) {
          return const Center(child: Text('Data tahun tidak lengkap'));
        }

        // Ordered newest-to-oldest to match the reference dropdown behavior
        final years = <String>[
          isipertanian[16].tahun.toString(), // tahun n
          isipertanian[8].tahun.toString(),  // tahun n-1
          isipertanian[0].tahun.toString(),  // tahun n-2
        ];

        final pages = <Widget>[
          const PertanianPanganC(),
          const PertanianPanganB(),
          const PertanianPanganA(),
        ];

        final int safeIndex = _selectedIndex.clamp(0, years.length - 1);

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
                      'Tahun',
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
                          years.length,
                          (i) => Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                              years[i],
                              style: const TextStyle(
                                color: Color(0xFF212121),
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                        ),
                        items: List.generate(years.length, (i) {
                          final isSelected = i == safeIndex;
                          return DropdownMenuItem<int>(
                            value: i,
                            child: Container(
                              width: 130,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 10,
                              ),
                              color: isSelected
                                  ? const Color(0xFFDCD6DE)
                                  : Colors.transparent,
                              child: Text(
                                years[i],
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