import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wua_mobile/core/di/injection_container.dart';
import 'package:wua_mobile/core/errors/exceptions.dart';
import 'package:wua_mobile/core/l10n/l10n.dart';
import 'package:wua_mobile/core/services/services.dart';
import 'package:wua_mobile/core/theme/colors.dart';
import 'package:wua_mobile/core/theme/spacing.dart';
import 'package:wua_mobile/core/theme/theme_extensions.dart';
import 'package:wua_mobile/features/farmer_services/data/datasources/farmer_services_remote_datasource.dart';
import 'package:wua_mobile/features/farmer_services/data/models/farmer_document_model.dart';
import 'package:wua_mobile/features/farmer_services/data/services/current_user_helper.dart';
import 'package:wua_mobile/features/farmer_services/data/services/pdf_share_helper.dart';
import 'package:wua_mobile/shared/widgets/shimmer.dart';
import 'package:wua_mobile/shared/widgets/wua_scaffold.dart';

/// Displays farmer/society KYC & land documents from `/api/documents`,
/// with download/share and file upload support.
class FarmerDocumentsPage extends StatefulWidget {
  const FarmerDocumentsPage({super.key, this.remoteDataSource});

  final FarmerServicesRemoteDataSource? remoteDataSource;

  @override
  State<FarmerDocumentsPage> createState() => _FarmerDocumentsPageState();
}

class _FarmerDocumentsPageState extends State<FarmerDocumentsPage> {
  bool _isLoading = true;
  bool _isUploading = false;
  String? _error;
  List<FarmerDocumentModel> _documents = const [];

  @override
  void initState() {
    super.initState();
    _loadDocuments();
  }

  Future<void> _loadDocuments() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final remote =
          widget.remoteDataSource ?? sl<FarmerServicesRemoteDataSource>();
      final user = await resolveCurrentUser(context);

      final docs = await remote.getDocuments(
        refTableId: resolveFarmerMemberId(user),
        societyId: user?.societyId,
      );

      if (!mounted) return;
      setState(() {
        _documents = docs;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = formatServiceError(e, 'Unable to load documents.');
      });
    }
  }

  Future<void> _downloadAndShare(FarmerDocumentModel doc) async {
    final uuid = doc.fileUuid;
    if (uuid == null || uuid.isEmpty) {
      SnackBarService.showWarning(
        'No downloadable file UUID linked to ${doc.fileName}.',
        context: context,
      );
      return;
    }

    try {
      final remote =
          widget.remoteDataSource ?? sl<FarmerServicesRemoteDataSource>();
      final bytes = await remote.downloadDocumentBytes(uuid);
      await PdfShareHelper.shareBytes(
        bytes: bytes,
        fileName: doc.fileName,
        text: doc.description ?? doc.docType,
      );
    } on UnauthorizedException catch (e) {
      if (mounted) {
        SnackBarService.showError(
          e.message.isNotEmpty
              ? e.message
              : 'Document download requires WUA staff permission.',
          context: context,
        );
      }
    } catch (e) {
      if (mounted) {
        SnackBarService.showError('Download failed: $e', context: context);
      }
    }
  }

  Future<void> _pickAndUpload() async {
    if (_isUploading) return;

    final user = await resolveCurrentUser(context);
    final memberId = resolveFarmerMemberId(user);
    final societyId = user?.societyId;

    if (memberId == null || societyId == null) {
      if (mounted) {
        SnackBarService.showWarning(
          'Farmer profile and society ID are required to upload documents.',
          context: context,
        );
      }
      return;
    }

    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'jpg', 'jpeg', 'png'],
    );
    final file = result.singleOrNull;
    if (file == null || file.path == null) return;

    setState(() => _isUploading = true);
    try {
      final remote =
          widget.remoteDataSource ?? sl<FarmerServicesRemoteDataSource>();
      await remote.uploadDocument(
        filePath: file.path!,
        fileName: file.name,
        docType: 'FARMER_KYC',
        refTableId: memberId,
        societyId: societyId,
      );
      if (!mounted) return;
      SnackBarService.showSuccess('Document uploaded!', context: context);
      await _loadDocuments();
    } on UnauthorizedException catch (e) {
      if (mounted) {
        SnackBarService.showError(
          e.message.isNotEmpty
              ? e.message
              : 'Document upload requires WUA Secretary / Admin permission.',
          context: context,
        );
      }
    } catch (e) {
      if (mounted) {
        SnackBarService.showError('Upload failed: $e', context: context);
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return WuaScaffold(
      title: l10n.documentsAndKyc,
      subtitle: l10n.kycAndLandRecords,
      showBackButton: true,
      scrollable: true,
      onRefresh: _loadDocuments,
      errorMessage: _error,
      onRetry: _loadDocuments,
      floatingActionButton: Padding(
        padding: const EdgeInsets.only(bottom: 84),
        child: FloatingActionButton.extended(
          onPressed: _isUploading ? null : _pickAndUpload,
          backgroundColor: AppColors.canalGreen,
          foregroundColor: Colors.white,
          icon: _isUploading
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.upload_file_rounded),
          label: Text(_isUploading ? l10n.uploading : l10n.uploadDocument),
        ),
      ),
      body: _isLoading
          ? _buildSkeleton()
          : _documents.isEmpty
          ? Padding(
              padding: const EdgeInsets.symmetric(vertical: 48),
              child: Center(
                child: Text(l10n.noDocumentsUploadedYet),
              ),
            )
          : Column(
              children: [
                ..._documents.map(
                  (d) => _DocumentTile(
                    doc: d,
                    onDownload: () => _downloadAndShare(d),
                  ),
                ),
                const SizedBox(height: 88),
              ],
            ),
    );
  }

  Widget _buildSkeleton() {
    return const Column(
      children: [
        ShimmerCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShimmerText(width: 160, height: 16),
              SizedBox(height: 6),
              ShimmerText(width: 120, height: 12),
            ],
          ),
        ),
        SizedBox(height: AppSpacing.sm),
        ShimmerCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ShimmerText(width: 140, height: 16),
              SizedBox(height: 6),
              ShimmerText(width: 100, height: 12),
            ],
          ),
        ),
      ],
    );
  }
}

class _DocumentTile extends StatelessWidget {
  const _DocumentTile({required this.doc, required this.onDownload});

  final FarmerDocumentModel doc;
  final VoidCallback onDownload;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      margin: const EdgeInsets.only(bottom: AppSpacing.sm),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.cardBorder),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.primary.withValues(alpha: 0.12),
            child: const Icon(
              Icons.description_outlined,
              color: AppColors.primary,
              size: 20,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  doc.fileName,
                  style: context.labelLarge.bold.withColor(colors.textPrimary),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  [
                    if (doc.docType != null) doc.docType!,
                    if (doc.docStatus != null) doc.docStatus!,
                    if (doc.fiscalYear != null) 'FY ${doc.fiscalYear!}',
                  ].join('  •  '),
                  style: context.caption.withColor(colors.textSecondary),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Download & Share',
            icon: const Icon(
              Icons.download_rounded,
              color: AppColors.canalGreen,
            ),
            onPressed: onDownload,
          ),
        ],
      ),
    );
  }
}
