{{/* vim: set filetype=mustache: */}}
{{/*
Expand the name of the chart.
*/}}
{{- define "ignite.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
Create a default fully qualified app name.
We truncate at 63 chars because some Kubernetes name fields are limited to this (by the DNS naming spec).
If release name contains chart name it will be used as a full name.
*/}}
{{- define "ignite.fullname" -}}
{{- if .Values.fullnameOverride -}}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- $name := default .Chart.Name .Values.nameOverride -}}
{{- if contains $name .Release.Name -}}
{{- .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{/*
Create chart name and version as used by the chart label.
*/}}
{{- define "ignite.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
Selector labels
*/}}
{{- define "ignite.selectorLabels" -}}
app.kubernetes.io/name: {{ include "ignite.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end -}}

{{/*
Fail early on values from an older chart (included by the labels, which every template renders first)
*/}}
{{- define "ignite.checkValues" -}}
{{- if not (hasKey .Values.networkPolicy "restrictEgress") -}}
{{- fail "The values miss settings of this chart version (e.g., reused from an older release by helm upgrade --reuse-values): upgrade with --reset-then-reuse-values instead" -}}
{{- end -}}
{{- end -}}

{{/*
Common labels
*/}}
{{- define "ignite.labels" -}}
{{- include "ignite.checkValues" . -}}
helm.sh/chart: {{ include "ignite.chart" . }}
{{ include "ignite.selectorLabels" . }}
{{- if .Values.labels }}
{{ include "common.tplvalues.render" (dict "value" .Values.labels "context" $) }}
{{- end }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end -}}

{{/*
Pod labels
*/}}
{{- define "ignite.podLabels" -}}
{{ include "ignite.selectorLabels" . }}
{{- if .Values.podLabels }}
{{ include "common.tplvalues.render" (dict "value" .Values.podLabels "context" $) }}
{{- end }}
{{- end -}}

{{/*
Test pod labels (without the selector labels, so that the Service, PDB and NetworkPolicy do not select the test pods)
*/}}
{{- define "ignite.testLabels" -}}
{{- include "ignite.checkValues" . -}}
helm.sh/chart: {{ include "ignite.chart" . }}
app.kubernetes.io/name: {{ include "ignite.name" . }}-test
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/component: test
{{- if .Values.labels }}
{{ include "common.tplvalues.render" (dict "value" .Values.labels "context" $) }}
{{- end }}
{{- if .Chart.AppVersion }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
{{- end }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end -}}

{{/*
Activation job pod labels (without the selector labels, so that the Services do not route clients to the job pod and
the Kubernetes IP finder does not take it for a node)
*/}}
{{- define "ignite.activationJobLabels" -}}
app.kubernetes.io/name: {{ include "ignite.name" . }}-activate
app.kubernetes.io/instance: {{ .Release.Name }}
app.kubernetes.io/component: cluster-activate
{{- end -}}

{{/*
Validate the values
*/}}
{{- define "ignite.validate" -}}
{{- if .Values.memoryConfiguration -}}
{{- fail "memoryConfiguration is not supported, as Ignite 2.19 removed MemoryConfiguration (configure the data regions in dataStorage.extraConfiguration)" -}}
{{- end -}}
{{- if (.Values.tracing).enabled -}}
{{- fail "tracing.enabled is not supported, as Ignite 2.19 removed its OpenCensus tracing" -}}
{{- end -}}
{{- if and .Values.authentication.enabled (not .Values.persistence.enabled) -}}
{{- fail "authentication.enabled requires persistence.enabled (Ignite keeps the users in its persistent metastorage)" -}}
{{- end -}}
{{- if and .Values.ssl.clientConnector.enabled (not .Values.ssl.enabled) -}}
{{- fail "ssl.clientConnector.enabled requires ssl.enabled (the client connector uses the stores of the nodes); without it, clients would connect without encryption" -}}
{{- end -}}
{{- end -}}

{{/*
Common annotations
*/}}
{{- define "ignite.annotations" -}}
{{- if .Values.annotations }}
{{ include "common.tplvalues.render" (dict "value" .Values.annotations "context" $) }}
{{- end }}
{{- end -}}

{{/*
Pod annotations
*/}}
{{- define "ignite.podAnnotations" -}}
{{- if .Values.podAnnotations }}
{{ include "common.tplvalues.render" (dict "value" .Values.podAnnotations "context" $) }}
{{- end }}
{{- end -}}

{{/*
Return the proper image name
*/}}
{{- define "ignite.image" -}}
{{- $registryName := .Values.image.registry -}}
{{- $repositoryName := .Values.image.repository -}}
{{- $tag := .Values.image.tag | default .Chart.AppVersion | toString -}}
    {{- if .Values.global }}
        {{- if .Values.global.imageRegistry }}
            {{- $registryName = .Values.global.imageRegistry -}}
        {{- end }}
    {{- end }}
{{- printf "%s/%s:%s" $registryName $repositoryName $tag -}}
{{- end -}}

{{/*
The Apache Ignite version of the image
*/}}
{{- define "ignite.igniteVersion" -}}
{{- $version := include "ignite.string" (dict "name" "igniteVersion" "value" .Values.igniteVersion) | default (.Values.image.tag | default .Chart.AppVersion | toString) -}}
{{- if not (regexMatch "^[0-9]+\\.[0-9]+" $version) -}}
{{- fail (printf "The Ignite version of the image is not known from %q: set igniteVersion to it (e.g., 2.19.0), as the chart refuses rolling upgrades across Ignite minor versions by it" $version) -}}
{{- end -}}
{{- $version -}}
{{- end -}}

{{/*
Return the proper activation job image name
*/}}
{{- define "ignite.activationJob.image" -}}
{{- $registryName := .Values.activationJob.image.registry -}}
{{- $repositoryName := .Values.activationJob.image.repository -}}
{{- $tag := .Values.activationJob.image.tag | toString -}}
    {{- if .Values.global }}
        {{- if .Values.global.imageRegistry }}
            {{- $registryName = .Values.global.imageRegistry -}}
        {{- end }}
    {{- end }}
{{- printf "%s/%s:%s" $registryName $repositoryName $tag -}}
{{- end -}}

{{/*
A value that must be a string (Helm reads an unquoted 12345678 in a values file as 1.2345678e+07, and 2.20 as 2.2)
*/}}
{{- define "ignite.string" -}}
{{- if not (or (kindIs "string" .value) (kindIs "invalid" .value)) -}}
{{- fail (printf "%s must be a string: put it in quotes in a values file, or pass it with --set-string" .name) -}}
{{- end -}}
{{- default "" .value -}}
{{- end -}}

{{/*
Create the name of the service account to use
*/}}
{{- define "ignite.serviceAccountName" -}}
    {{- if .Values.serviceAccount.create -}}
        {{ default (include "ignite.fullname" .) .Values.serviceAccount.name }}
    {{- else -}}
        {{ default "default" .Values.serviceAccount.name }}
    {{- end -}}
{{- end -}}

{{/*
ServiceAccount annotations
*/}}
{{- define "ignite.serviceAccountAnnotations" -}}
{{- $annotations := dict -}}
{{- if .Values.serviceAccount.annotations }}
    {{- $annotations = merge $annotations (include "common.tplvalues.render" (dict "value" .Values.serviceAccount.annotations "context" $) | fromYaml) -}}
{{- end }}
{{- with (include "ignite.annotations" .) }}
    {{- $annotations = merge $annotations (. | fromYaml) -}}
{{- end }}
{{- if gt (len $annotations) 0 }}
    {{- $annotations | toYaml -}}
{{- end }}
{{- end -}}

{{/*
A password from an existing Secret or the chart-managed Secret <fullname>-<suffix> (optional, unless required is true)
*/}}
{{- define "ignite.secretKeyRef" -}}
valueFrom:
  secretKeyRef:
    {{- if .existing }}
    name: {{ .existing }}
    key: {{ default .default .key }}
    {{- else }}
    name: {{ include "ignite.fullname" .context }}-{{ .suffix }}
    key: {{ .default }}
    {{- end }}
    {{- if not .required }}
    optional: true
    {{- end }}
{{- end -}}
