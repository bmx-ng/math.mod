#include "fit_path.h"

namespace bmxpath {
// Chord-length parameters reduce each fit to a 2x2 least-squares solve
// for the control point distances along the shared endpoint tangents.
class BezierReducer final : public PathReducer {
    std::vector<double> lengths;
public:
    BezierReducer(const std::vector<Point>& points,double tol,bool loop,std::vector<Anchor>& output)
        :PathReducer(points,tol,loop,output),lengths(points.size()) {
        for (size_t i=1;i<points.size();++i)
            lengths[i]=lengths[i-1]+(point(i)-point(i-1)).length();
    }
private:
    Point tangent(size_t i,bool outgoing) const {
        size_t n=samples.size()-1;
        if (!closed && !i) return (point(1)-point(0)).unit();
        if (!closed && i==n) return (point(n)-point(n-1)).unit();
        Point a=(point(i)-point(i ? i-1 : n-1)).unit();
        Point b=(point(i==n ? 1 : i+1)-point(i)).unit();
        if (a.dot(b)<0.5) return outgoing ? b : a;
        return (a+b).unit();
    }

    bool fitSpan(size_t l,size_t r,Point& b,Point& c,size_t& split) const override {
        // Keep sharp turns as corners instead of rounding across them.
        double sharp=0.5;
        size_t corner=0;
        for (size_t i=l+1;i<r;++i) {
            double cosine=(point(i)-point(i-1)).unit().dot((point(i+1)-point(i)).unit());
            if (cosine<sharp) { sharp=cosine; corner=i; }
        }
        if (corner) { split=corner; return false; }
        Point a=point(l),d=point(r),u=tangent(l,true),v=tangent(r,false)*-1;
        double length=lengths[r]-lengths[l];
        if (!(length>0)) return false;
        auto parameter=[&](size_t i){ return (lengths[i]-lengths[l])/length; };
        double xx=0,xy=0,yy=0,xz=0,yz=0;
        for (size_t i=l+1;i<r;++i) {
            double t=parameter(i),s=1-t;
            Point x=u*(3*s*s*t),y=v*(3*s*t*t);
            Point z=point(i)-(a+(d-a)*(t*t*(3-2*t)));
            xx+=x.dot(x); xy+=x.dot(y); yy+=y.dot(y);
            xz+=x.dot(z); yz+=y.dot(z);
        }
        double det=xx*yy-xy*xy;
        double h=length/3,k=h;
        if (det>1e-12) {
            h=(xz*yy-yz*xy)/det;
            k=(yz*xx-xz*xy)/det;
            if (!(h>0 && k>0 && h<=length && k<=length)) h=k=length/3;
        }
        b=a+u*h;
        c=d+v*k;
        // The difference between a cubic subspan and its sample chord
        // is itself a cubic. Bound it by all four control vectors, including
        // those between samples, so a loop cannot pass a vertex-only test.
        double worst=tolerance;
        Point previous=a,derivative=b-a;
        for (size_t i=l+1;i<=r;++i) {
            double t=parameter(i),s=1-t,dt=t-parameter(i-1);
            Point p=a*(s*s*s)+b*(3*s*s*t)+c*(3*s*t*t)+d*(t*t*t);
            Point slope=(b-a)*(s*s)+(c-b)*(2*s*t)+(d-c)*(t*t);
            Point step=(point(i)-point(i-1))*(1./3);
            double error=std::max({(p-point(i)).length(),
                (previous+derivative*dt-point(i-1)-step).length(),
                (p-slope*dt-point(i)+step).length()});
            if (!std::isfinite(error)) return false;
            if (error>worst) { worst=error; split=std::min(i,r-1); }
            previous=p;
            derivative=slope;
        }
        return worst<=tolerance;
    }

};

bool fitBezier(std::vector<Point> points,double tolerance,bool closed,std::vector<Anchor>& output) {
    output.clear();
    if (!prepare(points,tolerance,closed)) return false;
    if (points.size()<(closed ? 4u : 2u)) return true;
    return BezierReducer(points,tolerance,closed,output).run();
}
} // namespace bmxpath

extern "C" int bmx_curves_fit_path(const void* data,int count,double tolerance,int closed,void* dest) {
    using namespace bmxpath;
    std::vector<Anchor> path;
    if (!fitBezier(readPoints(data,count),tolerance,closed,path)) return -1;
    if (path.size()<2) return 0;
    const size_t segments=closed ? path.size() : path.size()-1;
    for (size_t i=0;i<segments;++i) {
        auto& start=path[i];
        auto& end=path[(i+1)%path.size()];
        Point third=(end.p-start.p)*(1./3);
        // Represent straight runs as constant-speed cubics for SCubicBezier.
        Point cubic[]={start.p,start.cubic ? start.out : start.p+third,
                      start.cubic ? end.in : end.p-third,end.p};
        std::memcpy(static_cast<char*>(dest)+i*sizeof(cubic),cubic,sizeof(cubic));
    }
    return int(segments);
}
