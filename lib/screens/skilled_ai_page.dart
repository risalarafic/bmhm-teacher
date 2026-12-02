import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../bloc/skilled_ai_bloc/skilled_ai_bloc.dart';
import '../service/base_service.dart';
import 'skilled_ai_chat_page.dart';

class SkilledAiPage {
  static Widget create(BuildContext context) {
    final service = Provider.of<BaseService>(context, listen: false);
    return Provider<SkilledAiBloc>(
      create: (_) => SkilledAiBloc(service: service),
      dispose: (_, bloc) => bloc.dispose(),
      child: Consumer<SkilledAiBloc>(
        builder: (_, bloc, _) => SkilledAiChatPage(bloc: bloc),
      ),
    );
  }
}
