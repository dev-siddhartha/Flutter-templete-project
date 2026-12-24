#!/usr/bin/env node
const fs = require('fs');
const path = require('path');
const name = process.argv[2];
if (!name || !/^[a-z][a-z0-9]*(?:_[a-z0-9]+)*$/.test(name)) {
  console.error('Usage: node generate_feature.js feature_name [--screen-only]');
  process.exit(1);
}
const root = path.join(__dirname, 'lib', 'features', name);
if (fs.existsSync(root)) {
  console.error('Feature already exists');
  process.exit(1);
}
const dirs = process.argv.includes('--screen-only')
  ? ['presentation/screens', 'presentation/widgets']
  : ['domain/entities', 'domain/repositories', 'data/models', 'data/repositories', 'presentation/screens', 'presentation/widgets', 'presentation/bloc'];
for (const dir of dirs) fs.mkdirSync(path.join(root, dir), { recursive: true });
const className = name.split('_').map((part) => part[0].toUpperCase() + part.slice(1)).join('') + 'Screen';
const fileName = name + '_screen.dart';
const screen = `import 'package:flutter/widgets.dart';

class ${className} extends StatelessWidget {
  const ${className}({super.key});

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}
`;
fs.writeFileSync(path.join(root, 'presentation', 'screens', fileName), screen);
fs.writeFileSync(path.join(root, name + '.dart'),
  "export 'package:flutter_template/features/" + name + "/presentation/screens/" + fileName + "';\n");
console.log('Created ' + root);
