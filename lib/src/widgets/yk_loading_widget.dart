import 'package:flutter/material.dart';
import 'package:yk_flutter_core/src/widgets/yk_text_widget.dart';
import 'package:yk_flutter_core/src/core/yk_core_info.dart';

class YkLoadingWidget extends StatelessWidget {
  final String text;

  const YkLoadingWidget({super.key, this.text = ""});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Center(child: CircularProgressIndicator(color: YkCoreInfo.mainColor)),
        (text.isNotEmpty)
            ? Container(margin: const EdgeInsets.only(top: 2), child: YkTextWidget(text, style: TextStyle(color: YkCoreInfo.mainColor)))
            : Container(),
      ],
    );
  }
}
