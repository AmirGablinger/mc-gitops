# chaos experiments (stage 3) - NOT synced by ArgoCD: run by hand, one at a time
kept simple on purpose (my call): 01 = a database dies (data plane), 02 = the mesh control plane dies.
more later only if these teach something new (ideas: east-west gateway down, latency to Postgres - git history).

every experiment = steady state -> hypothesis -> inject -> observe -> learn (the comment at the top of each file).
1. terminal 1: ./steady-state.sh            (staging, every 2s: /health = app alive, login = app + Postgres + Redis)
2. terminal 2: kubectl --context <ctx> apply -f <experiment>.yaml      (the file says which cluster)
3. watch terminal 1 + the logs the file names. it stops by itself (duration) or: kubectl delete -f <experiment>.yaml
4. write the result (held / broke + why) under "results" at the end of the file

contexts:  EKS = arn:aws:eks:eu-central-1:540091792486:cluster/mc-cluster
           GKE = gke_project-57ee0c88-3e71-4ff6-a16_europe-west3-a_mc-dr
Chaos Mesh only acts on what the selector names; start with mode: one / a short duration (small blast radius).
