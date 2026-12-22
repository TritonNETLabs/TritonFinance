{{/*
Common template helpers for the Triton Finance chart
*/}}

{{/*
"true" when this release was installed with the Sure chart, the app Triton Finance
is based on. Its names have to stay: Kubernetes refuses to change a Deployment's
selector, and Helm would delete the database cluster and create an empty one
under the new name. The answer is kept in .Values, so the cluster is asked once.
*/}}
{{- define "triton-finance.upgradesSure" -}}
{{- if eq (toString .Values.upgradeFromSure) "" -}}
{{- $fullname := .Values.fullnameOverride | default (contains "sure" .Release.Name | ternary .Release.Name (printf "%s-sure" .Release.Name)) | trunc 63 | trimSuffix "-" -}}
{{- $web := lookup "apps/v1" "Deployment" .Release.Namespace (printf "%s-web" $fullname) -}}
{{- $selector := dig "spec" "selector" "matchLabels" dict $web -}}
{{- $found := and (eq (get $selector "app.kubernetes.io/name") "sure") (eq (get $selector "app.kubernetes.io/instance") .Release.Name) -}}
{{- if and (not $found) (.Capabilities.APIVersions.Has "postgresql.cnpg.io/v1") -}}
{{- $cluster := lookup "postgresql.cnpg.io/v1" "Cluster" .Release.Namespace "sure-db" -}}
{{- $found = eq (dig "metadata" "labels" "app.kubernetes.io/instance" "" $cluster) .Release.Name -}}
{{- end -}}
{{- $_ := set .Values "upgradeFromSure" $found -}}
{{- end -}}
{{- .Values.upgradeFromSure -}}
{{- end -}}

{{- define "triton-finance.name" -}}
{{- $default := eq (include "triton-finance.upgradesSure" .) "true" | ternary "sure" .Chart.Name -}}
{{- default $default .Values.nameOverride | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{- define "triton-finance.fullname" -}}
{{- if .Values.fullnameOverride -}}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- $name := include "triton-finance.name" . -}}
{{- if contains $name .Release.Name -}}
{{- .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{- define "triton-finance.labels" -}}
app.kubernetes.io/name: {{ include "triton-finance.name" . }}
helm.sh/chart: {{ .Chart.Name }}-{{ .Chart.Version | replace "+" "_" }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end -}}

{{- define "triton-finance.selectorLabels" -}}
app.kubernetes.io/name: {{ include "triton-finance.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end -}}

{{- define "triton-finance.image" -}}
{{- printf "%s:%s" .Values.image.repository (default .Chart.AppVersion .Values.image.tag) -}}
{{- end -}}

{{- define "triton-finance.serviceAccountName" -}}
{{- include "triton-finance.fullname" . -}}
{{- end -}}

{{/* The CNPG cluster's name, user and database; a release that came from Sure keeps the old defaults */}}
{{- define "triton-finance.cnpgClusterName" -}}
{{- $name := .Values.cnpg.cluster.name | default (printf "%s-db" (include "triton-finance.fullname" .)) -}}
{{- and (eq $name "triton-finance-db") (eq (include "triton-finance.upgradesSure" .) "true") | ternary "sure-db" $name -}}
{{- end -}}

{{- define "triton-finance.cnpgAppUser" -}}
{{- $user := .Values.cnpg.cluster.appUser | default "triton_finance" -}}
{{- and (eq $user "triton_finance") (eq (include "triton-finance.upgradesSure" .) "true") | ternary "sure" $user -}}
{{- end -}}

{{- define "triton-finance.cnpgAppDatabase" -}}
{{- $database := .Values.cnpg.cluster.appDatabase | default "triton_finance" -}}
{{- and (eq $database "triton_finance") (eq (include "triton-finance.upgradesSure" .) "true") | ternary "sure" $database -}}
{{- end -}}

{{/* Compute Rails DATABASE_URL if CNPG cluster is enabled and no override provided */}}
{{- define "triton-finance.databaseUrl" -}}
{{- $explicit := (index .Values.rails.extraEnv "DATABASE_URL") -}}
{{- if $explicit -}}
{{- $explicit -}}
{{- else -}}
{{- if .Values.cnpg.cluster.enabled -}}
{{- $cluster := include "triton-finance.cnpgClusterName" . -}}
{{- $user := include "triton-finance.cnpgAppUser" . -}}
{{- $db := include "triton-finance.cnpgAppDatabase" . -}}
{{- printf "postgresql://%s:$(DB_PASSWORD)@%s-rw.%s.svc.cluster.local:5432/%s?sslmode=prefer" $user $cluster .Release.Namespace $db -}}
{{- else -}}
{{- "" -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{/* Compute Redis URL if no explicit override provided */}}
{{- define "triton-finance.redisUrl" -}}
{{- $explicit := (index .Values.rails.extraEnv "REDIS_URL") -}}
{{- if $explicit -}}
{{- $explicit -}}
{{- else -}}
  {{- if .Values.redisOperator.managed.enabled -}}
    {{- $name := .Values.redisOperator.name | default (printf "%s-redis" (include "triton-finance.fullname" .)) -}}
    {{- $host := printf "%s-master.%s.svc.cluster.local" $name .Release.Namespace -}}
    {{- printf "redis://default:$(REDIS_PASSWORD)@%s:6379/0" $host -}}
  {{- else if .Values.redisSimple.enabled -}}
    {{- $host := printf "%s-redis.%s.svc.cluster.local" (include "triton-finance.fullname" .) .Release.Namespace -}}
    {{- printf "redis://default:$(REDIS_PASSWORD)@%s:%d/0" $host (int (.Values.redisSimple.service.port | default 6379)) -}}
  {{- else -}}
    {{- "" -}}
  {{- end -}}
{{- end -}}
{{- end -}}

{{/* Check if Redis Sentinel is enabled and configured */}}
{{- define "triton-finance.redisSentinelEnabled" -}}
{{- if and .Values.redisOperator.managed.enabled .Values.redisOperator.sentinel.enabled (eq (.Values.redisOperator.mode | default "replication") "sentinel") -}}
true
{{- else -}}
{{- end -}}
{{- end -}}

{{/* Compute Redis Sentinel hosts (comma-separated list of host:port) */}}
{{- define "triton-finance.redisSentinelHosts" -}}
{{- if eq (include "triton-finance.redisSentinelEnabled" .) "true" -}}
  {{- $name := .Values.redisOperator.name | default (printf "%s-redis" (include "triton-finance.fullname" .)) -}}
  {{- $replicas := .Values.redisOperator.replicas | default 3 -}}
  {{- $port := .Values.redisOperator.probes.sentinel.port | default 26379 -}}
  {{- $hosts := list -}}
  {{- range $i := until (int $replicas) -}}
    {{- $host := printf "%s-sentinel-%d.%s-sentinel-headless.%s.svc.cluster.local:%d" $name $i $name $.Release.Namespace (int $port) -}}
    {{- $hosts = append $hosts $host -}}
  {{- end -}}
  {{- join "," $hosts -}}
{{- else -}}
{{- end -}}
{{- end -}}

{{/* Get Redis Sentinel master group name */}}
{{- define "triton-finance.redisSentinelMaster" -}}
{{- if eq (include "triton-finance.redisSentinelEnabled" .) "true" -}}
  {{- .Values.redisOperator.sentinel.masterGroupName | default "mymaster" -}}
{{- else -}}
{{- end -}}
{{- end -}}


{{/* Common secret name helpers to avoid complex inline conditionals in env blocks */}}
{{- define "triton-finance.appSecretName" -}}
{{- default (printf "%s-app" (include "triton-finance.fullname" .)) .Values.rails.existingSecret | default (printf "%s-app" (include "triton-finance.fullname" .)) -}}
{{- end -}}

{{- define "triton-finance.dbSecretName" -}}
{{- if .Values.cnpg.cluster.enabled -}}
  {{- if .Values.cnpg.cluster.existingSecret -}}
    {{- .Values.cnpg.cluster.existingSecret -}}
  {{- else -}}
    {{- default (printf "%s-db-app" (include "triton-finance.fullname" .)) .Values.cnpg.cluster.secret.name | default (printf "%s-db-app" (include "triton-finance.fullname" .)) -}}
  {{- end -}}
{{- else -}}
  {{- include "triton-finance.appSecretName" . -}}
{{- end -}}
{{- end -}}

{{- define "triton-finance.dbPasswordKey" -}}
{{- default "password" .Values.cnpg.cluster.secret.passwordKey -}}
{{- end -}}

{{- define "triton-finance.redisSecretName" -}}
  {{- if .Values.redisOperator.managed.enabled -}}
    {{- if .Values.redisOperator.auth.existingSecret -}}
      {{- .Values.redisOperator.auth.existingSecret -}}
    {{- else -}}
      {{- include "triton-finance.appSecretName" . -}}
    {{- end -}}
  {{- else if and .Values.redisSimple.enabled .Values.redisSimple.auth.enabled -}}
    {{- if .Values.redisSimple.auth.existingSecret -}}
      {{- .Values.redisSimple.auth.existingSecret -}}
    {{- else -}}
      {{- include "triton-finance.appSecretName" . -}}
    {{- end -}}
  {{- else -}}
    {{- include "triton-finance.appSecretName" . -}}
  {{- end -}}
{{- end -}}

{{- define "triton-finance.redisPasswordKey" -}}
  {{- if .Values.redisOperator.managed.enabled -}}
    {{- default "redis-password" .Values.redisOperator.auth.passwordKey -}}
  {{- else if and .Values.redisSimple.enabled .Values.redisSimple.auth.enabled -}}
    {{- default "redis-password" .Values.redisSimple.auth.passwordKey -}}
  {{- else -}}
    {{- default "redis-password" .Values.redis.passwordKey -}}
  {{- end -}}
{{- end -}}

{{/* Pipelock image string */}}
{{- define "triton-finance.pipelockImage" -}}
{{- $repo := "ghcr.io/pipelab-org/pipelock" -}}
{{- $tag := "3.8.0@sha256:9ac2bdf26ca104a5b2f5dfe4e90f0396ec9feb554152d50aac42f75ec268197f" -}}
{{- if .Values.pipelock.image -}}
{{- $repo = .Values.pipelock.image.repository | default $repo -}}
{{- $tag = .Values.pipelock.image.tag | default $tag -}}
{{- end -}}
{{- printf "%s:%s" $repo $tag -}}
{{- end -}}

{{/* Pipelock dedicated metrics listener: on when requested or when a ServiceMonitor scrapes it */}}
{{- define "triton-finance.pipelockMetricsEnabled" -}}
{{- if or (.Values.pipelock.metrics).enabled (.Values.pipelock.serviceMonitor).enabled -}}true{{- end -}}
{{- end -}}

{{- define "triton-finance.pipelockMetricsPort" -}}
{{- int ((.Values.pipelock.metrics).port | default 9091) -}}
{{- end -}}

{{/* Pipelock MCP upstream URL (auto-compute or explicit override) */}}
{{- define "triton-finance.pipelockUpstream" -}}
{{- $upstream := "" -}}
{{- if .Values.pipelock.mcpProxy -}}
{{- $upstream = .Values.pipelock.mcpProxy.upstream | default "" -}}
{{- end -}}
{{- if $upstream -}}
{{- $upstream -}}
{{- else -}}
{{- printf "http://%s:%d/mcp" (include "triton-finance.fullname" .) (int (.Values.service.port | default 80)) -}}
{{- end -}}
{{- end -}}
