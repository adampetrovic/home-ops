set default-list
set default-script
set quiet
set script-interpreter := ['bash', '-euo', 'pipefail']
set shell := ['bash', '-euo', 'pipefail', '-c']

repo_root := source_directory() + '/..'
kubernetes_api_endpoint := '10.0.80.99'

[doc('Add the Authelia OIDC context to the default kubeconfig and make it current')]
kubeconfig:
    command -v kubelogin >/dev/null
    ca="$(op read op://k8s/talsecret/CERTS_K8S_CRT | base64 -d | base64 | tr -d '\n')"
    kubectl config set-cluster home-ops --server=https://{{ kubernetes_api_endpoint }}:6443
    kubectl config set clusters.home-ops.certificate-authority-data "${ca}"
    kubectl config set-credentials oidc@home-ops \
        --exec-api-version=client.authentication.k8s.io/v1 \
        --exec-interactive-mode=IfAvailable \
        --exec-command=kubelogin \
        --exec-arg=get-token \
        --exec-arg=--oidc-issuer-url=https://auth.petrovic.network \
        --exec-arg=--oidc-client-id=kubernetes \
        --exec-arg=--oidc-pkce-method=S256 \
        --exec-arg=--oidc-extra-scope=profile \
        --exec-arg=--oidc-extra-scope=groups \
        --exec-arg=--oidc-extra-scope=offline_access
    kubectl config set-context home-ops --cluster=home-ops --user=oidc@home-ops
    kubectl config use-context home-ops

[doc('Sign in to the home-ops context with an Authelia device code, for sessions with no local browser')]
login:
    args=()
    while IFS= read -r arg; do args+=("${arg}"); done < <(
        kubectl config view --raw -o json | jq -r '.users[] | select(.name == "oidc@home-ops") | .user.exec.args[]'
    )
    kubelogin "${args[@]}" --grant-type=device-code --skip-open-browser >/dev/null

[doc('Delete Failed (including evicted) and Succeeded pods')]
delete-failed-pods:
    for phase in Failed Succeeded; do
        kubectl delete pods --field-selector "status.phase=${phase}" -A --ignore-not-found=true
    done

[doc('Lint YAML, build every Flux Kustomization path and render the cluster locally')]
validate: lint build test

[doc('Lint YAML in kubernetes/, bootstrap/ and .github/ with the repo .yamllint')]
lint:
    cd "{{ repo_root }}"
    yamllint --strict --config-file .yamllint kubernetes bootstrap .github
    printf 'yamllint: ok\n'

[doc('Run kustomize build on every Flux Kustomization spec.path in kubernetes/apps')]
build:
    cd "{{ repo_root }}"
    paths="$(
        find kubernetes/apps -name ks.yaml -print0 \
            | xargs -0 yq eval-all --no-doc \
                'select(.apiVersion == "kustomize.toolkit.fluxcd.io/*" and .kind == "Kustomization") | .spec.path' \
            | sort -u
    )"
    if [[ -z "${paths}" ]]; then
        printf 'no Flux Kustomization paths found\n' >&2
        exit 1
    fi
    count=0
    while IFS= read -r path; do
        if ! kustomize build "${path}" >/dev/null; then
            printf 'kustomize build failed: %s\n' "${path}" >&2
            exit 1
        fi
        count=$((count + 1))
    done <<< "${paths}"
    printf 'kustomize build: %d paths ok\n' "${count}"

[doc('Render every Flux Kustomization and HelmRelease offline with flate')]
test:
    cd "{{ repo_root }}"
    flate test --path kubernetes/apps --supply .flate/supply.yaml

[doc('Diff the rendered cluster against a Git revision with flate')]
diff base='origin/main':
    cd "{{ repo_root }}"
    flate diff --path kubernetes/apps --supply .flate/supply.yaml --base "{{ base }}" --output diff
