class MedicalReport {
  final String id;
  final DateTime reportDate;
  final String originalFilename;
  final String reportFileUrl;
  final List<dynamic> results;

  MedicalReport({
    required this.id,
    required this.reportDate,
    required this.originalFilename,
    required this.reportFileUrl,
    required this.results,
  });

  factory MedicalReport.fromJson(Map<String, dynamic> json) {
    return MedicalReport(
      id: json['id'],
      reportDate: DateTime.parse(json['report_date']),
      originalFilename: json['original_filename'],
      reportFileUrl: json['report_file_url'],
      results: json['results'],
    );
  }
}