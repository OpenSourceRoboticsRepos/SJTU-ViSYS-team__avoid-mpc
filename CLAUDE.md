# CLAUDE.md

Guidance for Claude Code (and people) working in this repository.

## What it is

Code of "Mapless Collision-Free Flight via MPC using Dual KD-Trees in Cluttered Environments" (IROS 2025,
arXiv 2503.10141). A quadrotor flies forward through obstacles without a map: every depth image becomes two
KD-trees (obstacle points and edge points), and a non-linear MPC (CasADi, IPOPT) plans 30 steps of 33 ms with
the three nearest obstacle points of every step in its cost. ROS 1 Noetic, C++; the simulator is a packaged
Unreal Engine 4 program with AirSim (Zenodo 15004895), not part of the repository.

## Layout

- `roswrapper/ros/src/avoid_mpc`: the planner. `src/AvoidanceStateMachine.cpp` (states, reference path, loop of at
  most `mpc_max_iter` solutions), `src/FrameKDMap.cpp` (depth image to KD-trees, key frames), `src/HighLvlMpc.cpp`
  (call of the generated solver), `tools/mpc_obstacle_casadi.py` (generates `so/mpc_obstacle_v2.so`),
  `config/mpc_parameters.yaml` (all parameters; `speed` is the desired speed).
- `roswrapper/ros/src/betaflight_ctrl`: low-level controller and state machine (take-off, hover, commands), messages.
- `roswrapper/ros/src/airsim_ros_pkgs`: bridge between AirSim and ROS. It resets the simulator when it starts and
  draws a random start within +-0.5 m.
- `roswrapper/AirLib`, `MavLinkCom`, `external/rpclib`: copies from AirSim.

## Build and run without Docker

README, sections 2 and 3. Three points that the README does not say:

- `libcasadi_nlpsol_ipopt.so` needs `libcoinmumps.so.3` from `thirdparty/lib`: put that folder in the loader's path
  (`ldconfig` or `LD_LIBRARY_PATH`), otherwise the planner dies with exit code -6.
- `avoid_mpc` does not declare `quadrotor_msgs`: in a clean workspace build `quadrotor_msgs` first.
- `settings.json` of the simulator has `"LocalHostIp": "192.168.0.100"`. On a computer without this address the
  simulator aborts at the start; use `127.0.0.1`.

## Docker

- `Dockerfile`: ROS Noetic, CasADi 3.6.4 from source as in the README, workspace, MPC library. User `pilot` (uid 1000);
  the Unreal program refuses to run as root.
- `docker/get_simulator.sh <sim>`: downloads the simulator (0.19 GB) and checks its md5.
- `docker/demo/run_demo.sh`: starts the simulator off screen and flies. Options go to `docker/demo/fly.py`:
  `--speeds 4 8 10 --flights 5 --goal 34`; `--overrides file.yaml` for other planner parameters;
  `--clock 0.5` runs the simulator at half speed with all nodes on its clock (for a slow computer);
  `--bridge-delay 3` starts `airsim_node` 3 s after the other nodes. Default: 3 flights at 4 and 3 at 8 m/s.
- A flight is a success only if the simulator's ground truth passes the goal and the simulator reports no contact
  after take-off. Output in `/out`: `flights.csv`, one folder per flight with `track.csv`, the ROS log and the
  authors' own bag.
- `docker/demo/flight.launch` includes the authors' launch file and only sets the speed and the bag folder.

```bash
docker build -t avoid-mpc-demo .
bash docker/get_simulator.sh <sim>
mkdir -p <out> && chmod 777 <out>
docker run --rm --init --gpus all -e NVIDIA_DRIVER_CAPABILITIES=all -v <sim>:/sim:ro -v <out>:/out \
  avoid-mpc-demo bash /opt/demo/run_demo.sh --speeds 4 8 --flights 5
```

`docker/demo/run_demo.sh` prints each criterion; the exit code covers only the working parts (`STRICT=1`: also the success rates).
`docker/suggested_fixes.patch` (edge points, 2 s wait after the reset) is not applied in the image.
