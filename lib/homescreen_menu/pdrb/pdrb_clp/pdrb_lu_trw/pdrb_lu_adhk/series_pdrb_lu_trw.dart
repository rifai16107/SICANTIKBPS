import 'package:bps_cilacap/Icons/back_icons_icons.dart';
import 'package:bps_cilacap/homescreen_menu/pdrb/pdrb_clp/pdrb_lu_trw/pdrb_lu_adhk/body_pdrb_lu_trw.dart';
import 'package:flutter/material.dart';

class SeriesPdrbLuTrw extends StatefulWidget {
  const SeriesPdrbLuTrw({super.key});

  @override
  State<SeriesPdrbLuTrw> createState() => _SeriesPdrbLuTrw();
}

class _SeriesPdrbLuTrw extends State<SeriesPdrbLuTrw> {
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
          'PDRB ADHK Menurut Lapus',
          style: TextStyle(fontSize: 16, color: Colors.white),
        ),
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            onPressed: () {
              showModalBottomSheet(
                backgroundColor: Colors.white,
                constraints: BoxConstraints.tight(
                  Size(screenWidth, screenHeight),
                ),
                context: context,
                builder: (context) {
                  return ListView(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(5),
                        alignment: Alignment.centerLeft,
                        child: const Text(
                          "KODE LAPANGAN USAHA",
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(2),
                        alignment: Alignment.centerLeft,
                        child: const Text(
                          "Sektor Primer:",
                          textAlign: TextAlign.justify,
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(2),
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'A = Pertanian, kehutanan, dan perikanan\n'
                          'B = Pertambangan dan penggalian',
                          textAlign: TextAlign.justify,
                        ),
                      ),

                      Container(
                        padding: const EdgeInsets.all(2),
                        alignment: Alignment.centerLeft,
                        child: const Text(
                          "Sektor Sekunder:",
                          textAlign: TextAlign.justify,
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(2),
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'C = Industri\n'
                          'D = Pengadaan listrik dan gas\n'
                          'E = Pengadaan air, pengelolaan sampah/limbah dan daur ulang\n'
                          'F = Konstruksi',
                          textAlign: TextAlign.left,
                        ),
                      ),

                      Container(
                        padding: const EdgeInsets.all(2),
                        alignment: Alignment.centerLeft,
                        child: const Text(
                          "Sektor Tersier:",
                          textAlign: TextAlign.justify,
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.all(2),
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'G = Perdagangan, reparasi mobil/motor\n'
                          'H = Transportasi dan pergudangan\n'
                          'I = Penyediaan akomodasi dan makan minum\n'
                          'J = Informasi dan komunikasi\n'
                          'K = Jasa keuangan dan asuransi\n'
                          'L = Real estate\n'
                          'M_N = Jasa perusahaan\n'
                          'O = Adm pemerintahan, pertahanan, dam jaminan sosial wajib\n'
                          'P = Jasa pendidikan\n'
                          'Q = Jasa kesehatan dan kegiatan sosial\n'
                          'R_S_T_U = Jasa lainnya',
                          textAlign: TextAlign.justify,
                        ),
                      ),
                    ],
                  );
                },
              );
            },
            icon: const Icon(Icons.info_outlined),
          ),
        ],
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
            height: 0.1 * screenHeight,
            color: Colors.white,
            child: Column(
              children: const [
                Text(
                  ' PDRB Triwulanan Atas Dasar Harga Konstan Menurut Lapangan Usaha di Kabupaten Cilacap (Milyar Rupiah) ',
                  style: TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                  textAlign: TextAlign.center,
                ),
                Text(
                  '',
                  style: TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.normal,
                    fontSize: 12,
                  ),
                ),
                Text(
                  'geser kolom berisi data ke kiri untuk melihat isian kolom lainnya',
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
            height: screenHeight * 0.83,
            width: screenWidth * 1,
            child: Column(
              children: const [
                Flexible(fit: FlexFit.tight, flex: 12, child: BodyPdrbLuTrw()),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
