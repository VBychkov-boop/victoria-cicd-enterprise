student_name = "victoria"
networks     = ["devops", "internal", "web"]

services = {
  "gitea" = {
    image   = "gitea/gitea"
    network = "devops"
    ports   = [{ internal = 3000, external = 4000 }]
  }
  "apache" = {
    image   = "httpd"
    network = "web"
    ports   = [{ internal = 80, external = 4001 }]
  }
}

vms = {
  "victoria-win11" = {
    os          = "win11"
    rdp_port    = 4002
    viewer_port = 4003
  }
  "victoria-win2025" = {
    os          = "win2025"
    rdp_port    = 4004
    viewer_port = 4006
  }
}
# Lesson 6 PR test
