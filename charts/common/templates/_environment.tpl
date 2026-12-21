{{/* vim: set filetype=mustache: */}}
{{/*
Generate environment variables.
{{- include "common.envvar.value" . -}}
*/}}
{{- define "common.envvar.value" -}}
{{- $allExtraEnv := default (dict) .Values.env.values -}}
{{- range $key, $value := $allExtraEnv }}
- name: {{ $key }}
  value: {{ include "common.tplvalues.render" (dict "value" $value "context" $) | quote }}
{{- end -}}
{{- end -}}

{{/*
Generate environment variables as refs.
{{- include "common.envvar.ref" . -}}
*/}}
{{- define "common.envvar.ref" -}}
{{- $allExtraEnv := default (dict) .Values.env.refs -}}
{{- range $key, $value := $allExtraEnv }}
- name: {{ $key }}
  valueFrom:
    fieldRef:
      fieldPath: {{ $value }}
{{- end -}}
{{- end -}}

{{/*
Generate ConfigMap based variables.
{{- include "common.envvar.configmap" . -}}
*/}}
{{- define "common.envvar.configmap" -}}
{{- $allEnvConfigMaps := default (dict) .Values.env.configmap -}}
{{- range $key, $value := $allEnvConfigMaps }}
- name: {{ $key }}
  valueFrom:
    configMapKeyRef:
      name: {{ $value.name }}
      key: {{ $value.key | quote }}
{{- end -}}
{{- end -}}

{{/*
Generate Secret based variables.
{{- include "common.envvar.secret" . -}}
*/}}
{{- define "common.envvar.secret" -}}
{{- $allEnvSecrets := default (dict) .Values.env.secret -}}
{{- range $key, $value := $allEnvSecrets }}
- name: {{ $key }}
  valueFrom:
    secretKeyRef:
      name: {{ $value.name }}
      key: {{ $value.secret | quote }}
{{- end -}}
{{- end -}}

{{/*
Generate Secrets based on Vault secrets.
{{- include "common.envvar.vaultSecret" . -}}
*/}}
{{- define "common.envvar.vaultSecret" -}}
{{- $allVaultSecrets := default (dict) .Values.env.vaultSecret -}}
{{- range $key, $value := $allVaultSecrets }}
- name: {{ $key }}
  valueFrom:
    secretKeyRef:
      name: {{ $value.secretName | default (printf "%s-vault" (include "common.names.fullname" $)) }}
      key: {{ $key }}
{{- end -}}
{{- end -}}

{{/*
Merge the parent's env into a sub-container's env (sub-container wins). Returns YAML.
Inherited vaultSecret entries keep pointing at the parent's secret. Inherited env.values are templated here, in the
parent's scope, so `{{ .Values.replicaCount }}` means the same as in the main container; the sub-container's own
env.values are templated later, in its own scope.
{{- include "common.envvar.inherit" (dict "parent" $ "child" .) -}}
*/}}
{{- define "common.envvar.inherit" -}}
{{- $env := deepCopy (default (dict) .parent.Values.env) -}}
{{- $values := dict -}}
{{- range $key, $value := default (dict) $env.values -}}
{{- $_ := set $values $key (include "common.tplvalues.render" (dict "value" $value "context" $.parent)) -}}
{{- end -}}
{{- if $values }}{{- $_ := set $env "values" $values -}}{{- end -}}
{{- range $key, $value := default (dict) $env.vaultSecret -}}
{{- $_ := set $value "secretName" (printf "%s-vault" (include "common.names.fullname" $.parent)) -}}
{{- end -}}
{{- mergeOverwrite $env (deepCopy (default (dict) .child.env)) | toYaml -}}
{{- end -}}
