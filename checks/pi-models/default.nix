{
  lib,
  runCommand,
  ...
}:
let
  seed = builtins.fromJSON (builtins.readFile ../../modules/dev/pi/models.seed.json);
  providers = seed.providers or { };

  # apiKey 只能是字面值、"$NAME" 环境变量插值或 "!command"
  validKey = value: builtins.isString value && (value != "");

  checkModel =
    provider: model:
    lib.optional (!(model ? id) || model.id == "") "${provider}: 模型缺少 id"
    ++ lib.optional (
      model ? input
      && !lib.all (
        item:
        builtins.elem item [
          "text"
          "image"
        ]
      ) model.input
    ) "${provider}/${model.id or "?"}: input 只能包含 text / image";

  checkProvider =
    name: provider:
    lib.optional (!(provider ? baseUrl)) "${name}: 缺少 baseUrl"
    ++ lib.optional (!(provider ? api)) "${name}: 缺少 api"
    ++ lib.optional (!(validKey (provider.apiKey or null))) "${name}: apiKey 必须是非空字符串"
    ++ lib.optional (!(builtins.isList (provider.models or [ ]))) "${name}: models 必须是数组"
    ++ lib.concatMap (checkModel name) (provider.models or [ ]);

  problems = lib.flatten (lib.mapAttrsToList checkProvider providers);
in
if problems == [ ] then
  runCommand "check-pi-models" { } ''
    touch $out
  ''
else
  throw ''
    pi models 种子文件有问题：
    ${lib.concatStringsSep "\n" problems}
  ''
