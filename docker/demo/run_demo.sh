#!/bin/bash
# Fly the released planner and compare with Fig. 6 (scenario 1) of the paper.
set -eo pipefail
source /opt/ros/noetic/setup.bash
source /opt/avoid-mpc/roswrapper/ros/devel/setup.bash
export ROS_MASTER_URI="${ROS_MASTER_URI:-http://127.0.0.1:11311}"
exec python3 /opt/demo/fly.py "$@"
