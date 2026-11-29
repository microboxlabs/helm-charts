{{/*
Expand the name of the chart.
*/}}
{{- define "trama-server.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
If release name contains chart name it will be used as a full name.
*/}}
{{- define "trama-server.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "trama-server.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/*
Common labels
*/}}
{{- define "trama-server.labels" -}}
helm.sh/chart: {{ include "trama-server.chart" . }}
{{ include "trama-server.selectorLabels" . }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}

{{/*
Selector labels
*/}}
{{- define "trama-server.selectorLabels" -}}
app.kubernetes.io/name: {{ include "trama-server.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
Create the name of the service account to use
*/}}
{{- define "trama-server.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "trama-server.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

{{/*
Secret holding the credentials encryption key. The chart never creates it.
*/}}
{{- define "trama-server.secretKeySecretName" -}}
{{- .Values.secretKey.existingSecret | default (printf "%s-secret-key" (include "trama-server.fullname" .)) }}
{{- end }}

{{/*
A ConfigMap entry, rendered unless the value is null or "".
Arguments: (list name value)
*/}}
{{- define "trama-server.entryIfSet" -}}
{{- $value := index . 1 -}}
{{- if not (or (kindIs "invalid" $value) (eq (toString $value) "")) }}
{{ index . 0 }}: {{ $value | toString | quote }}
{{- end }}
{{- end }}

{{/*
A ConfigMap entry, rendered unless the value is null. "" is a setting.
Arguments: (list name value)
*/}}
{{- define "trama-server.entryIfNotNull" -}}
{{- $value := index . 1 -}}
{{- if not (kindIs "invalid" $value) }}
{{ index . 0 }}: {{ $value | toString | quote }}
{{- end }}
{{- end }}

{{/*
A list, or one string, joined with commas.
*/}}
{{- define "trama-server.csv" -}}
{{- if kindIs "string" . }}{{ . }}{{ else }}{{ join "," (default (list) .) }}{{ end }}
{{- end }}

{{/*
Non-secret server settings, as ConfigMap data.
*/}}
{{- define "trama-server.config" -}}
{{- $downloads := .Values.downloads -}}
{{- if and $downloads.releaseToken.existingSecret (not $downloads.enabled) }}
{{- fail "downloads.releaseToken.existingSecret needs downloads.enabled: true" }}
{{- end }}
{{- if hasKey .Values "trustProxy" }}
{{- fail "trustProxy was removed: the server stops on TRAMA_TRUST_PROXY. Set trustedProxies to the ingress pods' CIDR ranges." }}
{{- end }}
{{- $oidc := .Values.oidc -}}
{{- $claims := $oidc.claims -}}
{{- $platform := .Values.platform -}}
TRAMA_BIND: {{ printf "0.0.0.0:%v" .Values.service.port | quote }}
TRAMA_DATA_DIR: {{ .Values.persistence.mountPath | quote }}
TRAMA_SECRET_KEY_FILE: "/var/run/trama/secret-key"
TRAMA_LOG_FORMAT: {{ .Values.logFormat | quote }}
{{- include "trama-server.entryIfSet" (list "RUST_LOG" .Values.logLevel) }}
{{- include "trama-server.entryIfSet" (list "TRAMA_PUBLIC_BASE_URL" .Values.publicBaseUrl) }}
{{- include "trama-server.entryIfSet" (list "TRAMA_OIDC_ISSUER" $oidc.issuer) }}
{{- include "trama-server.entryIfSet" (list "TRAMA_OIDC_AUDIENCE" (include "trama-server.csv" $oidc.audience)) }}
{{- include "trama-server.entryIfSet" (list "TRAMA_OIDC_AUTHORIZED_PARTIES" (include "trama-server.csv" $oidc.authorizedParties)) }}
{{- include "trama-server.entryIfSet" (list "TRAMA_OIDC_JWKS_URL" $oidc.jwksUrl) }}
{{- include "trama-server.entryIfSet" (list "TRAMA_OIDC_LEEWAY_SECONDS" $oidc.leewaySeconds) }}
{{- include "trama-server.entryIfNotNull" (list "TRAMA_OIDC_TENANT_CLAIM" $claims.tenant) }}
{{- include "trama-server.entryIfNotNull" (list "TRAMA_OIDC_EMAIL_CLAIM" $claims.email) }}
{{- include "trama-server.entryIfNotNull" (list "TRAMA_OIDC_EMAIL_VERIFIED_CLAIM" $claims.emailVerified) }}
{{- include "trama-server.entryIfNotNull" (list "TRAMA_OIDC_NAME_CLAIM" $claims.name) }}
{{- include "trama-server.entryIfNotNull" (list "TRAMA_OIDC_TENANT_NAME_CLAIM" $claims.tenantName) }}
{{- include "trama-server.entryIfNotNull" (list "TRAMA_OIDC_TEAMS_CLAIM" $claims.teams) }}
{{- include "trama-server.entryIfSet" (list "TRAMA_OIDC_VIEWER_CLIENT_ID" $oidc.viewer.clientId) }}
{{- include "trama-server.entryIfSet" (list "TRAMA_OIDC_VIEWER_SCOPE" $oidc.viewer.scope) }}
{{- include "trama-server.entryIfSet" (list "TRAMA_IDENTITY" .Values.identity) }}
{{- include "trama-server.entryIfSet" (list "TRAMA_DIRECTORY" .Values.directory) }}
{{- include "trama-server.entryIfSet" (list "TRAMA_PLATFORM_URL" $platform.url) }}
{{- include "trama-server.entryIfSet" (list "TRAMA_PLATFORM_ALLOW_HTTP_HOSTS" (include "trama-server.csv" $platform.allowHttpHosts)) }}
{{- include "trama-server.entryIfSet" (list "TRAMA_PLATFORM_TEAM_URL" $platform.teamUrl) }}
{{- include "trama-server.entryIfSet" (list "TRAMA_PLATFORM_CACHE_SECONDS" $platform.cacheSeconds) }}
{{- include "trama-server.entryIfSet" (list "TRAMA_PLATFORM_CACHE_ENTRIES" $platform.cacheEntries) }}
{{- include "trama-server.entryIfSet" (list "TRAMA_PLATFORM_TIMEOUT_SECONDS" $platform.timeoutSeconds) }}
{{- include "trama-server.entryIfSet" (list "TRAMA_PLATFORM_OFFLINE_GRACE_SECONDS" $platform.offlineGraceSeconds) }}
{{- include "trama-server.entryIfSet" (list "TRAMA_CORS_ORIGINS" (include "trama-server.csv" .Values.cors.origins)) }}
{{- include "trama-server.entryIfSet" (list "TRAMA_ALLOW_NETWORKS" (include "trama-server.csv" .Values.allowNetworks)) }}
{{- include "trama-server.entryIfSet" (list "TRAMA_VIEWER_CSP" .Values.viewerCsp) }}
{{- include "trama-server.entryIfSet" (list "TRAMA_KEEP_VERSIONS" .Values.keepVersions) }}
{{- include "trama-server.entryIfSet" (list "TRAMA_VIEWER_GRACE_SECONDS" .Values.viewerGraceSeconds) }}
{{- include "trama-server.entryIfSet" (list "TRAMA_MAX_RUNNING" .Values.maxRunning) }}
{{- include "trama-server.entryIfSet" (list "TRAMA_TRUSTED_PROXIES" (include "trama-server.csv" .Values.trustedProxies)) }}
{{- include "trama-server.entryIfSet" (list "TRAMA_TRUSTED_PROXY_HOPS" .Values.trustedProxyHops) }}
{{- include "trama-server.entryIfSet" (list "TRAMA_SSE_HEARTBEAT_SECONDS" .Values.sseHeartbeatSeconds) }}
{{- include "trama-server.entryIfSet" (list "TRAMA_RATE_PER_IP" .Values.ratePerIp) }}
{{- include "trama-server.entryIfSet" (list "TRAMA_WRITES_PER_MINUTE" .Values.writesPerMinute) }}
{{- if $downloads.enabled }}
TRAMA_DOWNLOADS_ENABLED: "true"
{{- include "trama-server.entryIfSet" (list "TRAMA_DOWNLOADS_DIR" $downloads.dir) }}
{{- include "trama-server.entryIfSet" (list "TRAMA_DOWNLOADS_MAX_FILE_MB" $downloads.maxFileMb) }}
{{- include "trama-server.entryIfSet" (list "TRAMA_DOWNLOADS_MAX_VERSION_MB" $downloads.maxVersionMb) }}
{{- include "trama-server.entryIfSet" (list "TRAMA_DOWNLOADS_KEEP_VERSIONS" $downloads.keepVersions) }}
{{- include "trama-server.entryIfSet" (list "TRAMA_DOWNLOADS_PER_MINUTE" $downloads.perMinute) }}
{{- include "trama-server.entryIfSet" (list "TRAMA_RELEASE_REQUESTS_PER_MINUTE" $downloads.releaseRequestsPerMinute) }}
{{- if $downloads.releaseToken.existingSecret }}
TRAMA_RELEASE_TOKEN_FILE: "/var/run/trama-release/release-token"
{{- end }}
{{- end }}
{{- end }}
