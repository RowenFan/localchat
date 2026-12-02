import 'package:flutter/material.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/model/chat/chat_attachment.dart';
import 'package:localsend_isolates/util/file_size_helper.dart';

final _compact = TextButton.styleFrom(
  minimumSize: const Size(0, 30),
  padding: const EdgeInsets.symmetric(horizontal: 6),
  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
  visualDensity: VisualDensity.compact,
);

class ChatAttachmentCard extends StatelessWidget {
  final ChatAttachment attachment;
  final bool outgoing;
  final double? progress;
  final VoidCallback? onOpen, onCancel, onReselect;
  const ChatAttachmentCard({required this.attachment, required this.outgoing, this.progress, this.onOpen, this.onCancel, this.onReselect, super.key});

  @override
  Widget build(BuildContext context) {
    final label = switch (attachment.state) {
      AttachmentState.offered => t.chat.fileOffered,
      AttachmentState.waiting => t.chat.fileWaiting,
      AttachmentState.transferring => t.chat.fileTransferring,
      AttachmentState.complete => outgoing ? t.chat.fileSent : t.chat.fileSaved,
      AttachmentState.rejected => t.chat.fileRejected,
      AttachmentState.cancelled => t.chat.fileCancelled,
      AttachmentState.failed => t.chat.fileFailed,
    };
    final colors = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final problem = {AttachmentState.failed, AttachmentState.cancelled, AttachmentState.rejected}.contains(attachment.state);
    return SizedBox(
      width: 280,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 10, 6, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: colors.primary.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(10)),
                  child: Icon(Icons.insert_drive_file_outlined, color: colors.primary, size: 22),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        attachment.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 2),
                      Wrap(
                        spacing: 8,
                        children: [
                          Text(attachment.size.asReadableFileSize, style: text.bodySmall?.copyWith(color: colors.onSurfaceVariant)),
                          Text(label, style: text.bodySmall?.copyWith(color: problem ? colors.error : colors.onSurfaceVariant)),
                        ],
                      ),
                    ],
                  ),
                ),
                if (onCancel != null) IconButton(tooltip: t.chat.cancelTransfer, onPressed: onCancel, icon: const Icon(Icons.close, size: 18)),
              ],
            ),
            if (attachment.state == AttachmentState.transferring)
              Padding(
                padding: const EdgeInsets.only(top: 10, right: 4),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(value: progress?.clamp(0, 1), minHeight: 4),
                ),
              ),
            if (onOpen != null || (outgoing && onReselect != null && problem))
              Padding(
                padding: const EdgeInsets.only(top: 6, left: 44),
                child: Wrap(
                  spacing: 4,
                  children: [
                    if (onOpen != null)
                      TextButton(
                        style: _compact,
                        onPressed: onOpen,
                        child: Text(attachment.state == AttachmentState.complete ? t.chat.openFile : t.chat.viewTransfer),
                      ),
                    if (outgoing && onReselect != null && problem)
                      TextButton(style: _compact, onPressed: onReselect, child: Text(t.chat.chooseFileAgain)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
