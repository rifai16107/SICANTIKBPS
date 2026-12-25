import 'package:bps_cilacap/homescreen_menu/pendidikan/pendidikan_cilacap/parsek/parsek_a.dart';
import 'package:bps_cilacap/homescreen_menu/pendidikan/pendidikan_cilacap/parsek/parsek_b.dart';
import 'package:bps_cilacap/homescreen_menu/pendidikan/pendidikan_cilacap/parsek/parsek_c.dart';
import 'package:bps_cilacap/restAPI/repository_pendidikan_parsek.dart';
import 'package:flutter/material.dart';

class BodySeriesParsek extends StatefulWidget {
  const BodySeriesParsek({super.key});

  @override
  State<BodySeriesParsek> createState() => _BodySeriesParsekState();
}

class _BodySeriesParsekState extends State<BodySeriesParsek> {
  final RepositoryParsek _repositoryParsek = RepositoryParsek();
  late final Future<dynamic> _future = _repositoryParsek.getData();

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

        final List isiparsek = snapshot.data as List;
        final years = [
          isiparsek.length > 6 ? isiparsek[6].tahun.toString() : 'Tahun 3',
          isiparsek.length > 3 ? isiparsek[3].tahun.toString() : 'Tahun 2',
          isiparsek.isNotEmpty ? isiparsek[0].tahun.toString() : 'Tahun 1',
        ];
        final pages = <Widget>[const ParsekC(), const ParsekB(), const ParsekA()];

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
                        value: _selectedIndex,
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
                          final isSelected = i == _selectedIndex;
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
                  index: _selectedIndex,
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