import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../bloc/leave_bloc/leave_bloc.dart';
import '../bloc/leave_bloc/leave_bloc_model.dart';
import '../models/leave_application.dart';
import '../service/base_service.dart';
import '../utils/constants/colors.dart';
import '../widgets/leave/apply_leave_sheet.dart';

class LeaveApplicationPage extends StatefulWidget {
  const LeaveApplicationPage({super.key, required this.bloc});

  final LeaveBloc bloc;

  static Widget create(BuildContext context) {
    final service = Provider.of<BaseService>(context, listen: false);
    return Provider<LeaveBloc>(
      create: (_) => LeaveBloc(service: service),
      child: Consumer<LeaveBloc>(
        builder: (_, bloc, _) => LeaveApplicationPage(bloc: bloc),
      ),
      dispose: (_, bloc) => bloc.dispose(),
    );
  }

  @override
  State<LeaveApplicationPage> createState() => _LeaveApplicationPageState();
}

class _LeaveApplicationPageState extends State<LeaveApplicationPage> {
  static final _dateFormat = DateFormat('d MMM yyyy');

  LeaveBloc get bloc => widget.bloc;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      bloc.load(context);
    });
  }

  Future<void> _apply() async {
    if (bloc.current.isSubmitting) return;
    final created = await showApplyLeaveSheet(context);
    if (created == null || !mounted) return;
    await bloc.apply(context, created);
  }

  String _dateRange(LeaveApplication item) {
    final from = _dateFormat.format(item.from);
    final to = _dateFormat.format(item.to);
    return from == to ? from : '$from – $to';
  }

  Color _statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'approved':
        return AppColors.primary;
      case 'rejected':
        return AppColors.red;
      default:
        return const Color(0xFFD97706);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<LeaveBlocModel>(
      stream: bloc.modelStream,
      initialData: bloc.current,
      builder: (context, snapshot) {
        final model = snapshot.data ?? LeaveBlocModel();
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: Scaffold(
            backgroundColor: AppColors.bg,
            appBar: AppBar(
              backgroundColor: AppColors.primary,
              foregroundColor: AppColors.white,
              elevation: 0,
              centerTitle: true,
              leading: IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.arrow_back),
              ),
              title: const Text(
                'Leave Application',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 20,
                ),
              ),
            ),
            floatingActionButton: Material(
              color: AppColors.primary,
              elevation: 4,
              shadowColor: Colors.black26,
              borderRadius: BorderRadius.circular(28),
              child: InkWell(
                onTap: model.isSubmitting ? null : _apply,
                borderRadius: BorderRadius.circular(28),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.add, color: AppColors.white, size: 20),
                      SizedBox(width: 6),
                      Text(
                        'Apply',
                        style: TextStyle(
                          color: AppColors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            body: Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'MY APPLICATIONS',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 13,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.1,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Expanded(child: _body(model)),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _body(LeaveBlocModel model) {
    if (model.isLoading) {
      return Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }
    if (model.error != null && model.applications.isEmpty) {
      return Center(
        child: Text(
          model.error!,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.grey, fontSize: 14),
        ),
      );
    }
    if (model.applications.isEmpty) {
      return const Text(
        'No leave applications yet.',
        style: TextStyle(
          color: AppColors.grey,
          fontSize: 14,
        ),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.only(bottom: 88),
      itemCount: model.applications.length,
      itemBuilder: (context, index) {
        final item = model.applications[index];
        return _ApplicationCard(
          application: item,
          dateLabel: _dateRange(item),
          statusColor: _statusColor(item.status),
        );
      },
    );
  }
}

class _ApplicationCard extends StatelessWidget {
  const _ApplicationCard({
    required this.application,
    required this.dateLabel,
    required this.statusColor,
  });

  final LeaveApplication application;
  final String dateLabel;
  final Color statusColor;

  @override
  Widget build(BuildContext context) {
    final attachment = application.attachmentName;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  application.typeLabel,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  application.status,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            application.reason,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.grey,
              fontSize: 13,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                Icons.calendar_today_outlined,
                size: 14,
                color: AppColors.primary,
              ),
              const SizedBox(width: 6),
              Text(
                dateLabel,
                style: TextStyle(
                  color: AppColors.primary,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (attachment != null) ...[
                const SizedBox(width: 12),
                Icon(
                  Icons.attach_file,
                  size: 14,
                  color: AppColors.primary,
                ),
                const SizedBox(width: 2),
                Expanded(
                  child: Text(
                    attachment,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
