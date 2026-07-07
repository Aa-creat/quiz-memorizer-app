import 'package:flutter/material.dart';

import '../models/deck_request.dart';
import 'study_page.dart';

class ReviewPage extends StatelessWidget {
  const ReviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    return StudyPage(request: DeckRequest.review());
  }
}
