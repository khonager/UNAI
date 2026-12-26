// Manually written attempts keep these tests independent of the callbacks.
const courseAnswers = {
  'planks': (
    practice: 'logs * 4',
    review: 'int makeTorches(int sticks) => sticks * 3;',
    mistake: 'logs + 4',
  ),
  'stock': (
    practice: 'stored + pickedUp',
    review: 'int netChange(int found, int spent) { return found - spent; }',
    mistake: 'stored - pickedUp',
  ),
  'clay': (
    practice: '(red + gray) * 3',
    review: 'int collectPlanks(int stored, int logs) => stored + logs * 4;',
    mistake: 'red + gray * 3',
  ),
  'bonus': (
    practice: 'crates >= 5 ? 2 : 0',
    review: 'int lightCost(int depth) => depth > 8 ? 3 : 1;',
    mistake: 'crates > 5 ? 2 : 0',
  ),
  'crate': (
    practice: 'held + found > 12 ? 12 : held + found',
    review:
        'int missingBlocks(int goal, int held) => '
        'held >= goal ? 0 : goal - held;',
    mistake: 'held > 12 ? 12 : held + found',
  ),
  'recipe': (
    practice: 'final int cost = 3 * logs + 2 * nails;\nreturn cost + 5;',
    review: '''int tileBalance(int packs, int used) {
  int tiles = packs * 6;
  return tiles - used;
}''',
    mistake: 'int cost = logs * 3 + nails * 2;\nreturn cost;',
  ),
  'ready': (
    practice:
        'final bool enough = beams >= walls * 3;\nreturn enough ? walls : 0;',
    review: '''int sellSpare(int stock, int reserved) {
  bool spare = stock > reserved;
  return spare ? stock - reserved : 0;
}''',
    mistake: 'bool enough = beams > walls * 3;\nreturn enough ? walls : 0;',
  ),
  'balance': (
    practice: 'int cash = coins;\ncash += 3 * sold;\ncash -= 4;\nreturn cash;',
    review: '''int toolCharge(int charge, int hits) {
  int left = charge;
  left -= hits * 2;
  return left > 0 ? left : 0;
}''',
    mistake: 'int cash = coins;\ncash += sold * (3 - 4);\nreturn cash;',
  ),
  'toll': (
    practice: '''int fee = carts * 3;
if (carts >= 4) {
  fee -= 2;
} else {
  fee += 1;
}
return fee;''',
    review: '''int buyLogs(int coins, int logs) {
  int left = coins;
  if (coins >= logs * 4) {
    left -= logs * 4;
  }
  return left;
}''',
    mistake: '''int fee = carts * 3;
if (carts > 4) {
  fee -= 2;
} else {
  fee += 1;
}
return fee;''',
  ),
  'slots': (
    practice: 'return crates.length < 6 ? 6 - crates.length : 0;',
    review: '''int cartFee(List<int> loads) {
  return loads.length == 0 ? 0 : loads.length * 2 + 3;
}''',
    mistake: 'return 6 - crates.length;',
  ),
  'queue': (
    practice: 'return orders.length > 0 ? orders[orders.length - 1] : 0;',
    review: '''int secondBid(List<int> bids) {
  return bids.length >= 2 ? bids[1] : 0;
}''',
    mistake: 'return orders.length > 0 ? orders[0] : 0;',
  ),
  'haul': (
    practice: '''int sum = 0;
for (int blocks in carts) {
  sum += blocks;
}
return sum;''',
    review: '''int bridgeGap(List<int> loads) {
  int need = 20;
  for (int tiles in loads) {
    need -= tiles;
  }
  return need > 0 ? need : 0;
}''',
    mistake: '''int sum = 0;
for (int blocks in carts) {
  sum = blocks;
}
return sum;''',
  ),
  'filter': (
    practice: '''int count = 0;
for (int size in stacks) {
  if (size >= 5) {
    count += 1;
  }
}
return count;''',
    review: '''int topUp(List<int> bins) {
  int need = 0;
  for (int n in bins) {
    if (n < 4) {
      need += 4 - n;
    }
  }
  return need;
}''',
    mistake: '''int count = 0;
for (int size in stacks) {
  if (size >= 5) {
    count += size;
  }
}
return count;''',
  ),
  'peak': (
    practice: '''int highest = 0;
for (int weight in weights) {
  if (weight > highest) {
    highest = weight;
  }
}
return highest;''',
    review: '''int priceSpread(List<int> bids) {
  int high = 0;
  int low = bids.length == 0 ? 0 : bids[0];
  for (int n in bids) {
    if (n > high) {
      high = n;
    }
    if (n < low) {
      low = n;
    }
  }
  return high - low;
}''',
    mistake: '''int highest = 0;
for (int weight in weights) {
  if (weight > highest) {
    highest += weight;
  }
}
return highest;''',
  ),
  'dispatch': (
    practice: '''int load = 0;
for (int n in stacks) {
  if (load + n <= 12) {
    load += n;
  }
}
return load;''',
    review: '''int dispatchPay(List<int> orders) {
  int left = 15;
  int coins = 0;
  for (int order in orders) {
    if (order > 0) {
      if (order <= left) {
        left -= order;
        coins += order + 2;
      }
    }
  }
  return coins;
}''',
    mistake: '''int load = 0;
for (int n in stacks) {
  if (n <= 12) {
    load += n;
  }
}
return load;''',
  ),
};
