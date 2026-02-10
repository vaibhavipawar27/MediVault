import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:medivault/models/medical_report.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:google_fonts/google_fonts.dart';

class ComparisonPage extends StatelessWidget {
  final MedicalReport report1;
  final MedicalReport report2;

  const ComparisonPage({super.key, required this.report1, required this.report2});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F2F5),
      appBar: AppBar(
        title: Text('Compare Reports', style: GoogleFonts.bangers(fontSize: 32, color: Colors.black)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: Row(
        children: [
          Expanded(child: _buildReportViewer(report1)),
          const VerticalDivider(width: 2, color: Colors.black),
          Expanded(child: _buildReportViewer(report2)),
        ],
      ),
    );
  }

  Widget _buildReportViewer(MedicalReport report) {
    bool isPdf = report.reportFileUrl.toLowerCase().endsWith('.pdf');
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: Text(
            'Date: ${DateFormat('yyyy-MM-dd').format(report.reportDate)}',
            style: GoogleFonts.patrickHand(fontWeight: FontWeight.bold),
          ),
        ),
        Expanded(
          child: Container(
            margin: const EdgeInsets.all(8),
            decoration: BoxDecoration(border: Border.all(color: Colors.black, width: 2)),
            child: isPdf
                ? SfPdfViewer.network(report.reportFileUrl)
                : Image.network(report.reportFileUrl, fit: BoxFit.contain),
          ),
        ),
      ],
    );
  }
}