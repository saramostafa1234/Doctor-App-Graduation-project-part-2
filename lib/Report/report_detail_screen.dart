import 'dart:io';
import 'package:flutter/material.dart';
import 'child_report_model.dart'; // تأكد أن المسار صحيح
import 'progress_model.dart'; // تأكد أن المسار صحيح
import 'report_remote_datasource.dart'; // تأكد أن المسار صحيح
import 'pdf_generator_service.dart'; // تأكد أن المسار صحيح
import 'pdf_share_service.dart'; // تأكد أن المسار صحيح
import 'package:http/http.dart' as http;
// import 'package:font_awesome_flutter/font_awesome_flutter.dart'; // إذا كنت تستخدمها

class ReportDetailScreen extends StatefulWidget {
  final ChildReportGroup reportGroup;
  final String authToken;

  const ReportDetailScreen({
    super.key,
    required this.reportGroup,
    required this.authToken,
  });

  @override
  State<ReportDetailScreen> createState() => _ReportDetailScreenState();
}

class _ReportDetailScreenState extends State<ReportDetailScreen> {
  final PdfGeneratorService _pdfGeneratorService = PdfGeneratorService();
  final PdfShareService _pdfShareService = PdfShareService();
  bool _isProcessingPdf = false;

  final Color _unifiedColor = const Color(0xFF2C73D9);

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
    // No progress fetching
  }

  Future<void> _generateAndSharePdf() async {
    if (_isProcessingPdf) return;
    if (mounted) {
      setState(() {
        _isProcessingPdf = true;
      });
    }

    try {
      // No progress fetching for PDF

      final String dynamicReportTitle = _formatReportTitle(
        widget.reportGroup.groupName,
      );

      final File pdfFile = await _pdfGeneratorService.generateReportPdf(
        widget.reportGroup,
      );
      await _pdfShareService.sharePdf(pdfFile, subject: dynamicReportTitle);
    } catch (e) {
      print("Error generating/sharing PDF in DetailScreen: $e");
    } finally {
      if (mounted) {
        setState(() {
          _isProcessingPdf = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final String dynamicReportTitle = _formatReportTitle(
      widget.reportGroup.groupName,
    );

    final int goodCount = widget.reportGroup.good.items.length;
    final int notGoodCount = widget.reportGroup.notGood.items.length;
    final int totalAttempts = goodCount + notGoodCount;
    final String testResultString = totalAttempts > 0
        ? '$goodCount/$totalAttempts'
        : 'N/A';

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: PreferredSize(
          preferredSize: const Size.fromHeight(90),
          child: Padding(
            padding: const EdgeInsets.only(top: 20),
            child: AppBar(
              leading: IconButton(
                icon: Icon(
                  Icons.keyboard_arrow_right_outlined,
                  size: 40,
                  color: _unifiedColor,
                ),
                onPressed: () {
                  Navigator.pop(context);
                },
              ),
              iconTheme: IconThemeData(color: _unifiedColor),
              title: Column(
                children: [
                  Text(
                    dynamicReportTitle,
                    style: TextStyle(color: _unifiedColor),
                  ),
                ],
              ),
              centerTitle: true,
              actions: [
                if (_isProcessingPdf)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16.0,
                    ), // تعديل الـ padding
                    child: SizedBox(
                      width: 24, // تعديل الحجم ليتناسب
                      height: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 3,
                        color: _unifiedColor,
                      ),
                    ),
                  )
                else
                  IconButton(
                    icon: Icon(Icons.share), // سيتم تلوينها بواسطة iconTheme
                    onPressed: _generateAndSharePdf,
                    tooltip: "مشاركة التقرير",
                  ),
              ],
            ),
          ),
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              _buildSectionTitle(context, 'المشاعر التي تم التدريب عليها:'),
              _buildTrainedEmotionsSection(
                context,
                widget.reportGroup.good.items,
                widget.reportGroup.notGood.items,
              ),
              const SizedBox(height: 24),
              _buildSectionTitle(context, 'ملخص أداء الطفل في الاختبار'),
              _buildPerformanceSummarySection(
                context,
                widget.reportGroup.good.items,
                widget.reportGroup.notGood.items,
              ),
              const SizedBox(height: 24),
              _buildSectionTitle(context, 'التوصيات:'),
              _buildRecommendationsSection(
                context,
                widget.reportGroup.recommendations.items,
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Text(
        title,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          fontWeight: FontWeight.bold,
          color: _unifiedColor,
        ),
      ),
    );
  }

  Widget _buildTrainedEmotionsSection(
    BuildContext context,
    List<ReportItem> goodItems,
    List<ReportItem> notGoodItems,
  ) {
    final List<Widget> emotionWidgets = [];

    for (var item in goodItems) {
      emotionWidgets.add(
        _buildEmotionItem(context, '${item.title}: ${item.message}', true),
      );
    }
    for (var item in notGoodItems) {
      emotionWidgets.add(
        _buildEmotionItem(context, '${item.title}: ${item.message}', false),
      );
    }

    if (emotionWidgets.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: Text(
          'لا توجد بيانات لعرضها في هذا القسم.',
          style: TextStyle(color: _unifiedColor),
          textDirection: TextDirection.rtl,
        ),
      );
    }

    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(children: emotionWidgets),
      ),
    );
  }

  Widget _buildEmotionItem(BuildContext context, String text, bool isGood) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        children: [
          Icon(
            isGood ? Icons.check_circle : Icons.info_outline,
            color: isGood ? Colors.green : _unifiedColor,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: _unifiedColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPerformanceSummarySection(
    BuildContext context,
    List<ReportItem> goodItems,
    List<ReportItem> notGoodItems,
  ) {
    final List<Widget> summaryWidgets = [];

    for (var item in goodItems) {
      summaryWidgets.add(
        _buildPerformanceItem(context, '${item.title}: ${item.message}'),
      );
    }
    for (var item in notGoodItems) {
      summaryWidgets.add(
        _buildPerformanceItem(context, '${item.title}: ${item.message}'),
      );
    }

    if (summaryWidgets.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: Text(
          'لا توجد بيانات لعرضها في هذا القسم.',
          style: TextStyle(color: _unifiedColor),
          textDirection: TextDirection.rtl,
        ),
      );
    }

    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: summaryWidgets,
        ),
      ),
    );
  }

  Widget _buildPerformanceItem(BuildContext context, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '• ',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: _unifiedColor,
            ),
          ),
          Expanded(
            child: Text(
              text,
              style: Theme.of(
                context,
              ).textTheme.bodyMedium?.copyWith(color: _unifiedColor),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecommendationsSection(
    BuildContext context,
    List<RecommendationItem> recommendationItems,
  ) {
    if (recommendationItems.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 8.0),
        child: Text(
          'لا توجد توصيات لعرضها.',
          style: TextStyle(color: _unifiedColor),
          textDirection: TextDirection.rtl,
        ),
      );
    }

    return Card(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: recommendationItems.map((item) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4.0),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '• ',
                    style: TextStyle(fontSize: 16, color: _unifiedColor),
                  ),
                  Expanded(
                    child: Text(
                      item.message,
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(color: _unifiedColor),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}
