// Copyright (C) 2026 Fiber
//
// All rights reserved. This script, including its code and logic, is the
// exclusive property of Fiber. Redistribution, reproduction,
// or modification of any part of this script is strictly prohibited
// without prior written permission from Fiber.
//
// Conditions of use:
// - The code may not be copied, duplicated, or used, in whole or in part,
//   for any purpose without explicit authorization.
// - Redistribution of this code, with or without modification, is not
//   permitted unless expressly agreed upon by Fiber.
// - The name "Fiber" and any associated branding, logos, or
//   trademarks may not be used to endorse or promote derived products
//   or services without prior written approval.
//
// Disclaimer:
// THIS SCRIPT AND ITS CODE ARE PROVIDED "AS IS" WITHOUT WARRANTY OF ANY KIND,
// EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO WARRANTIES OF MERCHANTABILITY,
// FITNESS FOR A PARTICULAR PURPOSE, OR NON-INFRINGEMENT. IN NO EVENT SHALL
// Fiber BE LIABLE FOR ANY DIRECT, INDIRECT, INCIDENTAL, SPECIAL,
// EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING BUT NOT LIMITED TO LOSS OF USE,
// DATA, PROFITS, OR BUSINESS INTERRUPTION) ARISING OUT OF OR RELATED TO THE USE
// OR INABILITY TO USE THIS SCRIPT, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
//
// Unauthorized copying or reproduction of this script, in whole or in part,
// is a violation of applicable intellectual property laws and will result
// in legal action.

import 'package:fiber_chrono/gen/database/tables.g.dart';
import 'package:fiber_chrono/src/errors/chrono_error_code.dart';
import 'package:fiber_chrono/src/errors/chrono_exception.dart';
import 'package:fiber_chrono/src/query/call_query.dart';

/// The conditions of [query] on the table of the calls.
///
/// It always holds a condition on the row id, which every row meets, so that
/// a query without filter still reads and deletes through the same path.
///
/// Throws a [ChronoException] of code [ChronoErrorCode.invalidQuery] when
/// [query] cannot run.
CallRowWhere Function(CallRowWhere o) callFilter(CallQuery query) {
  checkCallQuery(query);
  return (o) {
    o.id.gt(0);
    if (query.from case final from?) o.startedAt.gte(from.toUtc());
    if (query.to case final to?) o.startedAt.lt(to.toUtc());
    if (query.services case final services?) o.service.isIn(services);
    if (query.method case final method?) o.method.eq(method);
    if (query.isFailed case final isFailed?) isFailed ? o.errorType.isNotNull() : o.errorType.isNull();
    if (query.origins case final origins?) o.origin.isIn(origins);
    if (query.minDuration case final minDuration?) o.duration.gte(minDuration);
    if (query.reachabilities case final reachabilities?) o.context.reachability.isIn(reachabilities);
    if (query.isPowerSaving case final isPowerSaving?) o.context.isPowerSaving.eq(isPowerSaving);
    if (query.maxBatteryLevel case final level?) o.context.batteryLevel.lte(level);
    if (query.isForeground case final isForeground?) o.context.isForeground.eq(isForeground);
    return o;
  };
}

/// Throws a [ChronoException] of code [ChronoErrorCode.invalidQuery] when
/// [query] has a negative limit, or an end before its start.
void checkCallQuery(CallQuery query) {
  final limit = query.limit;
  if (limit != null && limit < 0) {
    throw ChronoException(code: ChronoErrorCode.invalidQuery, message: 'The limit is $limit: give 0 or more.');
  }
  final from = query.from;
  final to = query.to;
  if (from != null && to != null && to.isBefore(from)) {
    throw ChronoException(
      code: ChronoErrorCode.invalidQuery,
      message: 'The end $to is before the start $from: give an end at or after the start.',
    );
  }
}
