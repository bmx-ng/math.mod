#pragma once
#include "../polygon.mod/path_reduce.h"

namespace bmxpath {
bool fitBezier(std::vector<Point> points,double tolerance,bool closed,std::vector<Anchor>& output);
}
