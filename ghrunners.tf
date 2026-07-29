resource "kubernetes_namespace_v1" "arc_runners" {
  metadata {
    name = "arc-runners"
  }
}

resource "kubernetes_secret_v1" "github_auth" {
  metadata {
    name      = "github-auth"
    namespace = kubernetes_namespace_v1.arc_runners.metadata[0].name
  }

  data = {
    github_app_id              = var.github_app_id
    github_app_installation_id = var.github_app_installation_id
    github_app_private_key     = file("${path.module}/gh-private-key/arc-aks-runners-pw.2026-07-27.private-key.pem")
  }

  type = "Opaque"
}

resource "helm_release" "arc_runner_set" {
  name      = "github-runners"
  namespace = kubernetes_namespace_v1.arc_runners.metadata[0].name

  repository = "oci://ghcr.io/actions/actions-runner-controller-charts"
  chart      = "gha-runner-scale-set"

  depends_on = [
    helm_release.arc_controller
  ]

  values = [
    yamlencode({

      githubConfigUrl = "https://github.com/pacwilliams-org"

      githubConfigSecret = "github-auth"

      minRunners = 0
      maxRunners = 10

      runnerScaleSetName = "github-runners"

      template = {
        spec = {
          nodeSelector = {
            "kubernetes.io/os" = "linux"
          }
          labels = [
            "self-hosted",
            "ubuntu"
          ]
        }
      }
    })
  ]
}

resource "helm_release" "arc_runner_set_windows" {
  name      = "github-runners-windows"
  namespace = kubernetes_namespace_v1.arc_runners.metadata[0].name

  repository = "oci://ghcr.io/actions/actions-runner-controller-charts"
  chart      = "gha-runner-scale-set"

  values = [
    yamlencode({

      githubConfigUrl = "https://github.com/pacwilliams-org"

      githubConfigSecret = "github-auth"

      minRunners = 0
      maxRunners = 5

      runnerScaleSetName = "windows-runners"

      template = {
        spec = {
          nodeSelector = {
            "kubernetes.io/os" = "windows"
          }

          containers = [
            {
              name            = "runner"
              image           = "ghcr.io/faithlife/actions-runner-image:ltsc2022"
              imagePullPolicy = "IfNotPresent"
              command         = ["pwsh"]

              args = [
                "-c",
                "netsh int ipv4 add excludedportrange udp 65330 1 persistent; ./run.cmd --jitconfig $env:ACTIONS_RUNNER_INPUT_JITCONFIG"
              ]

              env = [
                {
                  name  = "DISABLE_RUNNER_UPDATE"
                  value = "true"
                },
                {
                  name  = "ACTIONS_RUNNER_REQUIRE_JOB_CONTAINER"
                  value = "false"
                }
              ]
            }
          ]

          labels = [
            "self-hosted",
            "windows"
          ]
        }
      }
    })
  ]
}
