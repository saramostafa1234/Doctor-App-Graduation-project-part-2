// lib/screens/report_list_screen.dart (أو مسارك الصحيح)
import "dart:io";
import "pdf_generator_service.dart";
import "pdf_share_service.dart";
import "progress_model.dart";
import "report_detail_screen.dart";
import "report_remote_datasource.dart";
import "package:flutter/material.dart";
import 'package:shared_preferences/shared_preferences.dart'; // لإدارة التوكن
// تأكد أن المسارات التالية صحيحة بالنسبة لمشروعك

import "package:http/http.dart" as http;

import "child_report_model.dart"; // افترض أن هذا النموذج موجود وصحيح

// تعريف استثناء مخصص إذا لم يكن موجودًا بالفعل
class ApiException implements Exception {
  final String message;
  final int? statusCode;
  ApiException(this.message, {this.statusCode});

  @override
  String toString() {
    return "ApiException: $message (StatusCode: $statusCode)";
  }
}

class ReportListScreen extends StatefulWidget {
  final String childId;
  const ReportListScreen({super.key, required this.childId});

  @override
  State<ReportListScreen> createState() => _ReportListScreenState();
}

class _ReportListScreenState extends State<ReportListScreen> {
  late Future<ChildReportResponse> _reportsFuture;
  ReportRemoteDataSource? _dataSource;
  final PdfGeneratorService _pdfGeneratorService = PdfGeneratorService();
  final PdfShareService _pdfShareService = PdfShareService();
  final Map<int, bool> _isProcessingPdf = {};
  final Map<int, ProgressResponse?> _fetchedProgressData = {};
  String? _authToken;
  bool _isLoadingToken = true;

  // تعريف اللون الأساسي هنا لتسهيل استخدامه
  final Color _primaryAppColor = const Color(0xFF2C73D9);

  String _formatReportTitle(String groupName) {
    switch (groupName) {
      case "فرحان":
        return "تقرير الفرح";
      case "حزين":
        return "تقرير الحزن";
      case "غضبان":
        return "تقرير الغضب";
      case "خائف":
        return "تقرير الخوف";
      case "خجول":
        return "تقرير الخجل";
      case "مندهش":
        return "تقرير الدهشة";
      case "يفكر":
        return "تقرير التفكير";
      case "التواصل اللفظي":
        return "تقرير التواصل اللفظي";
      case "التواصل غير اللفظي":
        return "تقرير التواصل غير اللفظي";
      default:
        return "تقرير $groupName";
    }
  }

  @override
  void initState() {
    super.initState();
    _initializeDataSourceAndFetchReports();
  }

  Future<String?> _getAuthToken() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt_token');
    print(
      "ReportListScreen - _getAuthToken: Token read from SharedPreferences ('jwt_token'): $token",
    );
    return token;
  }

  Future<void> _initializeDataSourceAndFetchReports() async {
    if (mounted) {
      setState(() {
        _isLoadingToken = true;
      });
    }
    _authToken = await _getAuthToken();
    print(
      "ReportListScreen - _initializeDataSourceAndFetchReports: Retrieved token: $_authToken",
    );

    if (_authToken != null && _authToken!.isNotEmpty) {
      _dataSource = ReportRemoteDataSourceImpl(
        client: http.Client(),
        authToken: _authToken!,
      );
      _reportsFuture = _dataSource!.getChildReport(widget.childId);
      print(
        "ReportListScreen: DataSource initialized and fetching reports with token.",
      );
    } else {
      _reportsFuture = Future.error(
        "User not authenticated or token not found. Please login.",
      );
      print(
        "ReportListScreen: Auth token not found or empty. Cannot initialize DataSource.",
      );
    }
    if (mounted) {
      setState(() {
        _isLoadingToken = false;
      });
    }
  }

  Future<void> _generateAndSharePdf(ChildReportGroup report) async {
    if (_dataSource == null) {
      print(
        "ReportListScreen - _generateAndSharePdf: DataSource is null. Auth token likely missing.",
      );
      return;
    }
    if (_isProcessingPdf[report.groupId] == true) return;

    if (mounted) {
      setState(() {
        _isProcessingPdf[report.groupId] = true;
      });
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            "جاري تحضير ملف ${report.groupName} للمشاركة...",
            textDirection: TextDirection.rtl,
          ),
        ),
      );
    }

    try {
      final File pdfFile = await _pdfGeneratorService.generateReportPdf(report);
      await _pdfShareService.sharePdf(
        pdfFile,
        subject: "تقرير شعور ${report.groupName}",
      );
    } catch (e) {
      print(
        "Error generating/sharing PDF in ReportListScreen (group ${report.groupId}): $e",
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "حدث خطأ أثناء تحضير الملف: $e",
              textDirection: TextDirection.rtl,
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isProcessingPdf[report.groupId] = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'التقارير',
          style: TextStyle(
            color: Color(0xFF2C73D9),
            fontWeight: FontWeight.bold,
            fontSize: 26,
          ),
          textAlign: TextAlign.center,
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Color(0xFF2C73D9)),
      ),
      body: _isLoadingToken
          ? Center(
              child: CircularProgressIndicator(
                semanticsLabel: "جاري تحميل بيانات المصادقة",
                color: _primaryAppColor, // استخدام اللون المعرف
              ),
            )
          : _dataSource == null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      "لم يتم العثور على معلومات المصادقة. يرجى تسجيل الدخول مرة أخرى.",
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16),
                      textDirection: TextDirection.rtl,
                    ),
                    const SizedBox(height: 20),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor:
                            _primaryAppColor, // استخدام اللون المعرف
                        foregroundColor: Colors.white, // لون النص على الزر
                      ),
                      onPressed: () {
                        print(
                          "ReportListScreen: 'تسجيل الدخول' button pressed from auth error message.",
                        );
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                "يرجى تسجيل الخروج ثم الدخول مجددًا.",
                                textDirection: TextDirection.rtl,
                              ),
                            ),
                          );
                        }
                      },
                      child: const Text("تسجيل الدخول"),
                    ),
                  ],
                ),
              ),
            )
          : FutureBuilder<ChildReportResponse>(
              future: _reportsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !_isLoadingToken) {
                  return Center(
                    child: CircularProgressIndicator(
                      semanticsLabel: "جاري تحميل التقارير",
                      color: _primaryAppColor, // استخدام اللون المعرف
                    ),
                  );
                }
                if (snapshot.hasError) {
                  String errorMessage = "حدث خطأ: ${snapshot.error}";
                  if (snapshot.error is ApiException) {
                    final apiError = snapshot.error as ApiException;
                    errorMessage =
                        "خطأ من الخادم (${apiError.statusCode}): ${apiError.message}";
                    if (apiError.statusCode == 401) {
                      errorMessage +=
                          "\nيرجى التأكد من تسجيل الدخول بشكل صحيح أو أن صلاحية الجلسة لم تنته.";
                    }
                  }
                  print(
                    "ReportListScreen - FutureBuilder Error: $errorMessage",
                  );
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Text(
                        errorMessage,
                        textAlign: TextAlign.center,
                        textDirection: TextDirection.rtl,
                      ),
                    ),
                  );
                }
                if (!snapshot.hasData || snapshot.data!.reports.isEmpty) {
                  print(
                    "ReportListScreen - FutureBuilder: No reports data or empty reports.",
                  );
                  return const Center(
                    child: Text(
                      "لا توجد تقارير لعرضها",
                      textDirection: TextDirection.rtl,
                    ),
                  );
                }

                final reports = snapshot.data!.reports;
                print(
                  "ReportListScreen - FutureBuilder: Displaying ${reports.length} reports.",
                );

                return ListView.builder(
                  itemCount: reports.length,
                  itemBuilder: (context, index) {
                    final report = reports[index];
                    final reportTitle = _formatReportTitle(report.groupName);
                    final bool isLoading =
                        _isProcessingPdf[report.groupId] ?? false;

                    return Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      elevation: 6,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(18),
                      ),
                      color: Colors.white,
                      child: Padding(
                        padding: const EdgeInsets.all(20.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              reportTitle,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 22,
                                color: Colors.black,
                              ),
                              textAlign: TextAlign.right,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'اسم الطفل : ${report.childName}',
                              style: const TextStyle(
                                color: Colors.black,
                                fontSize: 18,
                                fontWeight: FontWeight.w500,
                              ),
                              textAlign: TextAlign.right,
                            ),
                            const SizedBox(height: 18),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                SizedBox(
                                  width: 90,
                                  height: 44,
                                  child: ElevatedButton(
                                    onPressed: isLoading
                                        ? null
                                        : () => _generateAndSharePdf(report),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: _primaryAppColor,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      elevation: 0,
                                    ),
                                    child: isLoading
                                        ? const SizedBox(
                                            width: 24,
                                            height: 24,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2.0,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Text(
                                            'تنزيل',
                                            style: TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.white,
                                            ),
                                          ),
                                  ),
                                ),
                                SizedBox(
                                  width: 90,
                                  height: 44,
                                  child: ElevatedButton(
                                    onPressed: () {
                                      if (_authToken != null &&
                                          _authToken!.isNotEmpty) {
                                        Navigator.push(
                                          context,
                                          MaterialPageRoute(
                                            builder: (context) =>
                                                ReportDetailScreen(
                                                  reportGroup: report,
                                                  authToken: _authToken!,
                                                ),
                                          ),
                                        );
                                      } else {
                                        print(
                                          "ReportListScreen - 'عرض' button: Auth token is null or empty, cannot navigate to ReportDetailScreen.",
                                        );
                                      }
                                    },
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: _primaryAppColor,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                      ),
                                      elevation: 0,
                                    ),
                                    child: const Text(
                                      'عرض',
                                      style: TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }
}
