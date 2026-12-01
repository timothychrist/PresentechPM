import 'package:flutter/material.dart';
import 'package:presentech/core/constants/app_colors.dart';

void showAppMessage(BuildContext context,String message)=>ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(message),behavior:SnackBarBehavior.floating,backgroundColor:navy));
