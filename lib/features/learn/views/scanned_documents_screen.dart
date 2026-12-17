import 'package:flutter/material.dart';
import '../models/scanned_document.dart';
import '../services/scanned_document_service.dart';
import 'scanned_document_detail_screen.dart';
import 'ocr_study_scanner_screen.dart';

class ScannedDocumentsScreen extends StatefulWidget {
  const ScannedDocumentsScreen({super.key});

  @override
  State<ScannedDocumentsScreen> createState() => _ScannedDocumentsScreenState();
}

class _ScannedDocumentsScreenState extends State<ScannedDocumentsScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  List<ScannedDocument> _allDocs = [];
  List<ScannedDocument> _filteredDocs = [];
  bool _isLoading = true;
  String? _subject;

  @override
  void initState() {
    super.initState();
    _loadDocs();
    _searchCtrl.addListener(_applyFilter);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadDocs() async {
    setState(() => _isLoading = true);
    final docs = await ScannedDocumentService.instance.getDocuments();
    if (!mounted) return;
    setState(() {
      _allDocs = docs;
      _isLoading = false;
    });
    _applyFilter();
  }

  void _applyFilter() {
    final q = _searchCtrl.text.trim().toLowerCase();
    setState(() {
      _filteredDocs = _allDocs.where((d) {
        return (_subject == null || d.subject == _subject) &&
            (d.title.toLowerCase().contains(q) ||
                d.subject.toLowerCase().contains(q) ||
                d.rawText.toLowerCase().contains(q));
      }).toList();
    });
  }

  String _formatDate(DateTime dt) {
    final d = dt.toLocal();
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FB),
      appBar: AppBar(
        title: const Text(
          'Kho Tài Liệu Quét',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white),
        ),
        backgroundColor: const Color(0xFF0047AB),
        foregroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            tooltip: 'Quét tài liệu mới',
            icon: const Icon(Icons.document_scanner_rounded),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const OcrStudyScannerScreen(),
                ),
              );
              _loadDocs();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Tìm theo tiêu đề, môn học hoặc nội dung...',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded),
                        onPressed: () => _searchCtrl.clear(),
                      )
                    : null,
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: BorderSide(color: Colors.grey.shade300),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: 8,
                children: [
                  for (final subject in <String?>[
                    null,
                    'Toán học',
                    'Tiếng Anh',
                  ])
                    ChoiceChip(
                      label: Text(subject ?? 'Tất cả'),
                      selected: _subject == subject,
                      onSelected: (_) {
                        _subject = subject;
                        _applyFilter();
                      },
                    ),
                ],
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _filteredDocs.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.folder_open_rounded,
                            size: 64,
                            color: Colors.grey.shade400,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _allDocs.isEmpty
                                ? 'Chưa có tài liệu nào được lưu.\nHãy quét tài liệu và bấm "Lưu" nhé!'
                                : 'Không tìm thấy tài liệu phù hợp.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 15,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadDocs,
                    child: ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: _filteredDocs.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        final doc = _filteredDocs[index];
                        return Card(
                          elevation: 1.5,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            leading: Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                color: const Color(
                                  0xFF0047AB,
                                ).withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Icon(
                                doc.isMath
                                    ? Icons.calculate_outlined
                                    : Icons.description_rounded,
                                color: const Color(0xFF0047AB),
                              ),
                            ),
                            title: Text(
                              doc.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const SizedBox(height: 4),
                                Text(
                                  doc.rawText,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey.shade700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Row(
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.blue.shade50,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        doc.subject,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: Color(0xFF0047AB),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      _formatDate(doc.createdAt),
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.grey.shade500,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: () async {
                              final changed = await Navigator.push<bool>(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ScannedDocumentDetailScreen(
                                    document: doc,
                                  ),
                                ),
                              );
                              if (changed == true) {
                                _loadDocs();
                              }
                            },
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
