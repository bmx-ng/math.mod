#include "path_reduce.h"

namespace bmxpath {
bool simplify(std::vector<Point> points,double tolerance,bool closed,std::vector<Anchor>& output) {
    output.clear();
    if (!prepare(points,tolerance,closed)) return false;
    if (points.size()<(closed ? 4u : 3u)) {
        if (closed && points.size()>1) points.pop_back();
        for (auto p:points) output.emplace_back(p);
        return true;
    }
    return PathReducer(points,tolerance,closed,output).run();
}
} // namespace bmxpath

extern "C" int bmx_polygon_simplify_path(const void* data,int count,double tolerance,int closed,void* dest) {
    using namespace bmxpath;
    std::vector<Anchor> path;
    if (!simplify(readPoints(data,count),tolerance,closed,path)) return -1;
    for (size_t i=0;i<path.size();++i)
        std::memcpy(static_cast<char*>(dest)+i*sizeof(Point),&path[i].p,sizeof(Point));
    return int(path.size());
}
